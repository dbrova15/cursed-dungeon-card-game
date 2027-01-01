extends Control

const Arena := preload("res://game/ui/ArenaPlay.gd")
const Vow := preload("res://game/ui/GuardianVowLink.gd")
const Brazier := preload("res://game/board/Brazier.gd")
const Catalog := preload("res://game/ui/combat_vfx/BattleMotionCatalog.gd")
const Strokes := preload("res://game/ui/combat_vfx/BattleMotionStrokes.gd")
const Cards := preload("res://game/ui/combat_vfx/GuardianCardEffects.gd")
const Intent := preload("res://game/ui/combat_vfx/EnemyIntentMotion.gd")
const Signals := preload("res://game/ui/combat_vfx/BattleAnimationSignals.gd")
const GUARDIAN := "oathbearer"

enum Stage { IDLE, APPROACH, CONTACT, RECEIVED, PREVIEW }

@export var enabled := true
@export var catalog: Catalog
@export var shield_style: Strokes.Impacts.ShieldStyle
@export_range(0.16, 0.50, 0.01, "suffix:s") var brace_lead := 0.26
@export_range(0.0, 1.0, 0.05) var dust_strength := 0.82
@export_range(0.0, 0.6, 0.02) var brazier_strength := 0.26
@export var near_brazier: Brazier
@export var far_brazier: Brazier
@export var dust := Color("aa9074")
@export var hero_metrics: Control
@export var enemy_metrics: Control
@export var hero_metrics_effects: Control
@export var draw_slot: Control
@export var preview_values: Control

@onready var arena: Arena = get_parent()
@onready var vow: Vow = $VowLink
@onready var strokes := Strokes.new(self, shield_style)
@onready var cards := Cards.new(self, arena, catalog, shield_style)
@onready var enemy := Intent.new(strokes)
@onready var feedback := Signals.new(self)

var stage := Stage.IDLE
var elapsed := 0.0
var victorious := false
var _battle: DungeonBattle
var _forecast: DungeonBattle.TurnResult
var _result: DungeonBattle.TurnResult
var _intent: Control
var _picture: Rect2
var _guardian := false
var _preview_bonus := Vector2i.ZERO
var _specialized_blight := false

func _ready() -> void:
	feedback.hero_metrics = hero_metrics
	feedback.enemy_metrics = enemy_metrics
	feedback.hero_effects = hero_metrics_effects
	feedback.draw_slot = draw_slot
	feedback.preview_values = preview_values
	clear()

func present(run: DungeonRun, forecast: Dictionary) -> void:
	if not enabled or catalog == null:
		clear()
		return
	if run.battle != _battle:
		clear()
		_battle = run.battle
	_guardian = run.archetype_id == GUARDIAN
	_forecast = forecast.result
	var next: Dictionary = forecast.next_turn
	var step := 0
	var lesson: bool = run is TutorialRun and run.is_guard_lesson()
	if not lesson and not next.is_empty() and _forecast.step_energy > _forecast.pounce_loss:
		step = mini(int(next.energy), _forecast.step_energy - _forecast.pounce_loss)
	var bonuses := Vector2i(int(next.get("bonus_draw", 0)), step)
	var changed := bonuses != _preview_bonus
	_preview_bonus = bonuses
	if _guardian:
		vow.present(_forecast)
	if feedback.receive(_battle):
		_start(Stage.RECEIVED)
	elif changed and _preview_bonus != Vector2i.ZERO:
		_start(Stage.PREVIEW)

func prepare_contact(run: DungeonRun, cues: Dictionary[Callable, float],
		specialized_intent: bool, specialized_blight: bool) -> void:
	if not enabled or catalog == null:
		return
	_battle = run.battle
	_guardian = run.archetype_id == GUARDIAN
	_specialized_blight = specialized_blight
	enemy.arm(catalog, run, specialized_intent)
	vow.prepare_contact(cues)
	if not specialized_intent:
		cues[_brace] = brace_lead

func _brace() -> void:
	_intent = arena.get_node_or_null("ClashIntent/Picture") as Control
	_start(Stage.APPROACH)

func play_contact(run: DungeonRun, battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	vow.clear()
	if battle != _battle or result == null or catalog == null or not enabled:
		return
	_result = result
	_intent = arena.get_node_or_null("ClashIntent/Picture") as Control
	if not is_instance_valid(_intent):
		return
	_picture = _local_rect(_intent)
	enemy.confirm(result)
	feedback.confirm(result, _specialized_blight)
	var offsets: Array[Vector2] = cards.motion_offsets(result) if _guardian else []
	arena.accent_recoil(offsets, enemy.profile.recoil if enemy.profile != null else Vector2.ZERO)
	victorious = run.hero.hp > 0 and battle.hp == 0 and not result.seal_broken
	if victorious:
		arena.accent_finishing_intent()
		if is_instance_valid(near_brazier):
			near_brazier.react_to_impact(brazier_strength)
		if is_instance_valid(far_brazier):
			far_brazier.react_to_impact(brazier_strength * 0.57)
	_start(Stage.CONTACT)

func clear() -> void:
	stage = Stage.IDLE
	_battle = null
	_forecast = null
	_result = null
	_intent = null
	victorious = false
	_preview_bonus = Vector2i.ZERO
	vow.clear()
	enemy.clear()
	feedback.clear()
	set_process(false)
	queue_redraw()

func _start(next: Stage) -> void:
	stage = next
	elapsed = 0.0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if stage == Stage.PREVIEW and not arena.arrivals.is_empty():
		return
	elapsed += delta
	if stage not in [Stage.IDLE, Stage.APPROACH] and elapsed >= _duration():
		stage = Stage.IDLE
		set_process(false)
	queue_redraw()

func _duration() -> float:
	if stage != Stage.CONTACT:
		return 0.55
	return maxf(_contact_seconds() + (0.30 if victorious else 0.0), Intent.MAX_DURATION)

func _contact_seconds() -> float:
	return Arena.RECOIL_SECONDS + arena.impact_hold_seconds

func _draw() -> void:
	match stage:
		Stage.APPROACH:
			if is_instance_valid(_intent):
				enemy.approach(_local_rect(_intent), clampf(elapsed / brace_lead, 0.0, 1.0), enemy.forecast_brace(_forecast))
		Stage.CONTACT:
			_draw_contact()
		Stage.PREVIEW:
			if arena.arrivals.is_empty():
				feedback.preview(_preview_bonus != Vector2i.ZERO, elapsed / _duration())
		Stage.RECEIVED:
			feedback.received(elapsed / _duration())

func _draw_contact() -> void:
	if not is_instance_valid(_intent):
		return
	var time := elapsed / _contact_seconds()
	var picture := _local_rect(_intent)
	enemy.contact(_picture, elapsed, _result.hero_block_after_response > 0)
	if _guardian and time < 1.0:
		cards.draw(_result, picture, _battle.enemy.id, time)
	feedback.contact(elapsed / _duration(), picture)
	if victorious:
		var floor_point := Vector2(_picture.get_center().x, _picture.end.y + 48.0)
		strokes.marks.grit(floor_point, elapsed / _duration(), dust, dust_strength, _picture.size.y, true)
	elif _result.enemy_hp_lost > 0 or (_result.hero_block_used > 0 and not enemy.is_specialized()):
		strokes.marks.grit(_picture.end.lerp(_picture.position, 0.68) + Vector2(0, _picture.size.y * 0.42),
			time, dust, dust_strength * 0.44, _picture.size.y, false)

func _local_rect(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_rect()
