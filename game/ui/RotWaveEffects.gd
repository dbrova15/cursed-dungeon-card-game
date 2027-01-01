extends Control

const Arena := preload("res://game/ui/ArenaPlay.gd")
const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const WAVE := "enemy_catacomb_whisper_rot_wave"
const WHISPER := "enemy_catacomb_whisper"
const GUARDIAN := "oathbearer"

enum Stage { IDLE, APPROACH, CONTACT }
enum Outcome { DIRECT_HIT, PARTIAL_BLOCK, FULL_BLOCK }

@export var enabled := true
@export var blight_metrics: Control
@export var shield_style: Impacts.ShieldStyle
@export_range(0.20, 0.80, 0.01, "suffix:s") var approach_lead := 0.47
@export_range(0.28, 0.85, 0.01, "suffix:s") var contact_seconds := 0.58
@export var shield_rim := Color("c4ad7e")
@export var blight_highlight := Color("a6a66d")

@onready var arena := get_parent() as Arena
@onready var mist: ColorRect = $Mist
@onready var fog := mist.material as ShaderMaterial
@onready var strokes := Impacts.new(self, shield_style)

var stage := Stage.IDLE
var outcome := Outcome.DIRECT_HIT
var elapsed := 0.0
var block_used := 0
var direct_hp_lost := 0
var blight_gained := 0
var _battle: DungeonBattle
var _intent: Control
var _round := 0
var _guardian_shield := false
var _seam := Vector2.ZERO
var _height := 0.0

func _ready() -> void:
	clear()

static func handles(enemy_id: String, slot: int) -> bool:
	return enemy_id == WHISPER and slot == 2

func prepare_contact(run: DungeonRun, cues: Dictionary[Callable, float]) -> void:
	clear()
	if not enabled or not handles(run.battle.enemy.id, run.battle.intent_slot):
		return
	_battle = run.battle
	_round = _battle.round_number
	_guardian_shield = run.archetype_id == GUARDIAN
	cues[_approach] = approach_lead

func _approach() -> void:
	_intent = arena.get_node_or_null("ClashIntent") as Control
	if is_instance_valid(_intent):
		_start(Stage.APPROACH)

func play_contact(battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	if stage != Stage.APPROACH or battle != _battle or result == null or result.number != _round:
		return
	block_used = result.hero_block_used
	direct_hp_lost = maxi(0, result.hero_hp_lost - result.periodic_hero_hp)
	blight_gained = result.enemy_action_corruption_gained
	if direct_hp_lost == 0:
		outcome = Outcome.FULL_BLOCK
	elif block_used > 0:
		outcome = Outcome.PARTIAL_BLOCK
	else:
		outcome = Outcome.DIRECT_HIT
	# Після зіткнення мла лишається на місці удару, поки карти розходяться.
	_place_mist()
	_start(Stage.CONTACT)

func clear() -> void:
	stage = Stage.IDLE
	hide()
	set_process(false)
	_battle = null
	_intent = null
	block_used = 0
	direct_hp_lost = 0
	blight_gained = 0

func _start(next: Stage) -> void:
	stage = next
	elapsed = 0.0
	if stage == Stage.APPROACH:
		_place_mist()
	fog.set_shader_parameter("contacting", stage == Stage.CONTACT)
	fog.set_shader_parameter("outcome", outcome)
	fog.set_shader_parameter("progress", 0.0)
	show()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if stage == Stage.APPROACH and is_instance_valid(_intent):
		_place_mist()
	elif stage == Stage.CONTACT and elapsed >= contact_seconds:
		clear()
		return
	var duration := approach_lead if stage == Stage.APPROACH else contact_seconds
	fog.set_shader_parameter("progress", clampf(elapsed / duration, 0.0, 1.0))
	queue_redraw()

func _place_mist() -> void:
	var rect := _local_rect(_intent.get_node("Picture"))
	_height = rect.size.y
	_seam = Vector2(rect.position.x - _height * 0.27, rect.get_center().y)
	var source := rect.position.x + rect.size.x * 0.60
	var left := _seam.x - _height * 1.46
	var right := source + _height * 0.42
	mist.position = Vector2(left, _seam.y - _height * 0.71)
	mist.size = Vector2(right - left, _height * 1.34)
	fog.set_shader_parameter("source_x", (source - left) / mist.size.x)
	fog.set_shader_parameter("impact_x", (_seam.x - left) / mist.size.x)

func _draw() -> void:
	if stage != Stage.CONTACT:
		return
	var t := clampf(elapsed / contact_seconds, 0.0, 1.0)
	if block_used > 0 and _guardian_shield:
		strokes.shield(_seam, _height, 1.0, minf(t * 1.28, 1.0),
			outcome == Outcome.PARTIAL_BLOCK, shield_rim, true)
	_draw_blight(t)

func _draw_blight(time: float) -> void:
	if blight_gained <= 0 or blight_metrics == null or not blight_metrics.is_visible_in_tree() \
			or blight_metrics.get_child_count() < 2:
		return
	# Порядок HUD під час бою — енергія, Скверна, блок.
	var icon: Control = blight_metrics.get_child(1).get_node("Content/Metric/Icon")
	strokes.rim(_local_rect(icon), (time - 0.20) / 0.80, blight_highlight)

func _local_rect(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_rect()
