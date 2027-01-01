extends Control

const Arena := preload("res://game/ui/ArenaPlay.gd")
const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const HANDS := [Vector2(0.35, 0.65), Vector2(0.83, 0.49)]
const CHAIN_LINKS := 7

enum Stage { IDLE, APPROACH, CONTACT }
enum Kind { NONE, CHAIN, CURSE }

@export var enabled := true
@export var shield_style: Impacts.ShieldStyle
@export_range(0.15, 0.65, 0.01, "suffix:s") var approach_lead := 0.32
@export_range(0.14, 0.32, 0.01, "suffix:s") var hit_interval := 0.22
@export_range(0.22, 0.38, 0.01, "suffix:s") var beat_seconds := 0.30
@export var steel := Color("b8b8a8")
@export var impact_rim := Color("d6ad77")
@export_range(4.0, 28.0, 1.0, "suffix:px") var breach_gap := 12.0
@export_range(0.0, 1.0, 0.05) var blocked_curse_flash := 0.90

@onready var arena := get_parent() as Arena
@onready var strokes := Impacts.new(self, shield_style)
@onready var clouds: Array[ColorRect] = [$FirstCloud, $SecondCloud]
@onready var breach_label: Label = $Breach

var stage := Stage.IDLE
var elapsed := 0.0
var current_impact := -1
var impacts: Array[Dictionary] = []
var _battle: DungeonBattle
var _kind := Kind.NONE
var _intent: Control
var _round := 0
var _guardian := false
var _seam := Vector2.ZERO
var _breach_anchor := Vector2.ZERO
var _sources: Array[Vector2] = []
var _height := 0.0

func _ready() -> void:
	clear()

static func handles(enemy_id: String, slot: int) -> bool:
	return (enemy_id == "enemy_forgotten_slave" and slot == 2) or (enemy_id == "enemy_bone_priest" and slot == 4)

func prepare_contact(run: DungeonRun, cues: Dictionary[Callable, float]) -> void:
	clear()
	if not enabled or not handles(run.battle.enemy.id, run.battle.intent_slot):
		return
	_battle = run.battle
	_round = _battle.round_number
	_kind = Kind.CHAIN if _battle.enemy.id == "enemy_forgotten_slave" else Kind.CURSE
	_guardian = run.archetype_id == "oathbearer"
	cues[_approach] = approach_lead

func _approach() -> void:
	_intent = arena.get_node_or_null("ClashIntent") as Control
	if _intent != null:
		_place()
		_start(Stage.APPROACH)

func play_contact(battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	if stage != Stage.APPROACH or battle != _battle or result == null or result.number != _round:
		return
	if result.incoming_impacts.is_empty() or not is_instance_valid(_intent):
		clear()
		return
	_place()
	impacts = result.incoming_impacts
	if _kind == Kind.CHAIN:
		var row := _intent.get_global_rect()
		for card in arena.staged:
			row = row.merge(card.get_global_rect())
		# Напис стоїть під лінією зіткнення, поки карти відлітають у скид.
		_breach_anchor = get_global_transform().affine_inverse() * Vector2(row.get_center().x, row.end.y)
	_start(Stage.CONTACT)

func clear() -> void:
	stage = Stage.IDLE
	current_impact = -1
	impacts = []
	_battle = null
	_intent = null
	_kind = Kind.NONE
	for cloud in clouds:
		cloud.hide()
	breach_label.hide()
	hide()
	set_process(false)

func _start(next: Stage) -> void:
	stage = next
	elapsed = 0.0
	current_impact = -1
	show()
	set_process(true)
	_update_clouds()
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if stage == Stage.APPROACH and is_instance_valid(_intent):
		_place()
	elif stage == Stage.CONTACT:
		if elapsed >= hit_interval * (impacts.size() - 1) + beat_seconds:
			clear()
			return
		_update_impact()
	_update_clouds()
	queue_redraw()

func _place() -> void:
	var art: Control = _intent.get_node("Picture")
	var rect := get_global_transform().affine_inverse() * art.get_global_rect()
	_height = rect.size.y
	_seam = Vector2(rect.position.x - _height * 0.29, rect.get_center().y)
	_sources.clear()
	for point: Vector2 in HANDS:
		_sources.append(rect.position + rect.size * point)

func _update_impact() -> void:
	var next := mini(int(elapsed / hit_interval), impacts.size() - 1)
	if next != current_impact:
		current_impact = next
		var broken: int = impacts[next].broken_before
		breach_label.visible = broken > 0
		if broken > 0:
			BattleText.message(breach_label, "journal.breach_float", {"count": broken})
			breach_label.reset_size()
	if breach_label.visible:
		var time := _beat_time(current_impact)
		breach_label.position = _breach_anchor + Vector2(-breach_label.size.x * 0.5, breach_gap)
		breach_label.modulate.a = 1.0 - smoothstep(0.66, 1.0, time)

func _update_clouds() -> void:
	if _kind != Kind.CURSE:
		return
	if stage == Stage.APPROACH:
		_cloud(0, clampf(elapsed / approach_lead, 0.0, 1.0), false, 0)
		return
	for i in clouds.size():
		var time := _beat_time(i)
		if i >= impacts.size() or time < 0.0 or time >= 1.0:
			clouds[i].hide()
			continue
		# Друга хвиля виходить тільки після підтвердження другого удару.
		var casting := time < 0.26 and i > 0
		var resolved := impacts[i]
		var outcome := 2 if resolved.hp_lost == 0 else (1 if resolved.blocked > 0 else 0)
		_cloud(i, time / 0.26 if casting else time, not casting, outcome)

func _cloud(index: int, time: float, contact: bool, outcome: int) -> void:
	var cloud := clouds[index]
	var source := _sources[index]
	var left := _seam.x - _height * 1.22
	var right := source.x + _height * 0.36
	cloud.position = Vector2(left, source.y - _height * 0.75)
	cloud.size = Vector2(right - left, _height * 1.12)
	var material := cloud.material as ShaderMaterial
	material.set_shader_parameter("source_x", (source.x - left) / cloud.size.x)
	material.set_shader_parameter("impact_x", (_seam.x - left) / cloud.size.x)
	material.set_shader_parameter("progress", clampf(time, 0.0, 1.0))
	material.set_shader_parameter("contacting", contact)
	material.set_shader_parameter("outcome", outcome)
	cloud.show()

func _beat_time(index: int) -> float:
	return (elapsed - index * hit_interval) / beat_seconds

func _draw() -> void:
	if stage == Stage.APPROACH and _kind == Kind.CHAIN:
		var t := clampf(elapsed / approach_lead, 0.0, 1.0)
		_chain(_sources[0], _sources[0].lerp(_seam, t), 0.56 * t)
	elif stage == Stage.CONTACT and current_impact >= 0:
		_draw_contact(current_impact, clampf(_beat_time(current_impact), 0.0, 1.0))

func _draw_contact(index: int, time: float) -> void:
	var hit := impacts[index]
	var breached: bool = hit.broken_before > 0
	var wounded: bool = hit.hp_lost > 0
	var anchor := _seam + Vector2(-_height * 0.31, _height * 0.19) * smoothstep(0.05, 0.65, time) if breached else _seam
	if _kind == Kind.CHAIN:
		var reach := _seam.lerp(_sources[index], smoothstep(0.24, 1.0, time))
		_chain(_sources[index], reach, 1.0 - smoothstep(0.50, 1.0, time))
		if breached:
			strokes.sparks(_seam + Vector2(4, 9), time, 10, impact_rim)
	if _guardian and (hit.blocked > 0 or breached):
		var flash := 0.0
		if _kind == Kind.CURSE and index == 1 and not wounded:
			flash = blocked_curse_flash * smoothstep(0.0, 0.09, time) * (1.0 - smoothstep(0.20, 0.86, time))
		strokes.shield(anchor, _height, 1.0, time, breached or wounded, impact_rim, true, flash)
	if wounded:
		strokes.wound(_seam - Vector2(_height * 0.62, 0.0), _height, (time - 0.14) / 0.86)

func _chain(source: Vector2, tip: Vector2, alpha: float) -> void:
	var axis := tip - source
	var length := axis.length()
	if length < 5.0 or alpha <= 0.0:
		return
	var count := mini(CHAIN_LINKS, maxi(1, int(length / 9.0)))
	var spacing := length / count
	for i in count:
		var t := (i + 0.5) / count
		var center := source.lerp(tip, t) + Vector2.DOWN * sin(PI * t) * 7.0
		draw_set_transform(center, axis.angle(), Vector2(1.0, 0.43 if i % 2 == 0 else 0.71))
		draw_arc(Vector2.ZERO, spacing * 0.61, 0.0, TAU, 11, Color("262322", alpha), 3.0, true)
		draw_arc(Vector2.ZERO, spacing * 0.57, -2.65, 0.45, 8, Color(steel, alpha), 1.3, true)
	draw_set_transform(Vector2.ZERO)
