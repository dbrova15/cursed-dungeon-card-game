extends Control

const Arena := preload("res://game/ui/ArenaPlay.gd")
const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const GUARDIAN := "oathbearer"
const FORTITUDE := "oath_fortitude"
const CHARGE := "lab_decisive_charge"
const OATH_STRIKE := "oath_strike"
const HERO_BLOCK := -1

enum Stage { IDLE, PREVIEW, APPROACH, CONTACT, RECEIVED }

@export var enabled := true
@export var arena: Arena
@export var hero_metrics: Control
@export var carry_metrics: Control
@export var shield_style: Impacts.ShieldStyle
@export var bronze := Color("d5a970")
@export var steel := Color("e7edf0")
@export_range(0.25, 0.9, 0.01, "suffix:s") var glint_seconds := 0.56
@export_range(0.15, 0.5, 0.01, "suffix:s") var approach_lead := 0.32

@onready var strokes := Impacts.new(self, shield_style)

var draw_contact := true
var stage := Stage.IDLE
var elapsed := 0.0
var forecast_carry := 0
var links: Array[Vector2i] = []
var _battle: DungeonBattle
var _initial_block := 0
var _expected_round := 0
var _result: DungeonBattle.TurnResult
var _receipt: DungeonBattle.TurnResult
var _intent: Control

func _ready() -> void:
	reset()

func reset() -> void:
	settle()
	_battle = null
	_receipt = null

func present(run: DungeonRun, forecast: Dictionary) -> void:
	if not enabled or run.battle == null or run.archetype_id != GUARDIAN or run.oath.get("id") != FORTITUDE:
		reset()
		return
	if run.battle != _battle:
		reset()
		_battle = run.battle
	if run.phase != DungeonRun.Phase.PLAY or not arena.enabled or forecast.is_empty():
		return
	_initial_block = run.hero.block
	_expected_round = _battle.round_number
	var next: Dictionary = forecast.next_turn
	var carry := int(next.get("hero_block", 0))
	var next_links := block_links(forecast.result, _initial_block)
	var changed := carry != forecast_carry or links != next_links
	forecast_carry = carry
	links = next_links
	if _take_receipt():
		_start(Stage.RECEIVED)
	elif changed:
		if carry > 0 or not links.is_empty():
			_start(Stage.PREVIEW)
		else:
			_stop()

func _take_receipt() -> bool:
	if _receipt == null:
		return false
	var received := _battle.round_number == _receipt.number + 1 \
		and _initial_block == _receipt.hero_block_carried
	_receipt = null
	return received

static func block_links(result: DungeonBattle.TurnResult, initial_block: int) -> Array[Vector2i]:
	var source := HERO_BLOCK
	var connected: Array[Vector2i] = []
	# Блок карти поповнюється після її атаки. Враховуємо перше джерело, яке дало опору.
	for index in result.card_effects.size():
		var report := result.card_effects[index]
		if report.get("attack", {}).get("oath_block", 0) > 0:
			connected.append(Vector2i(source, index))
		if initial_block <= 0 and source == HERO_BLOCK and report.get("block", 0) > 0:
			source = index
	return connected

func prepare_contact(cues: Dictionary[Callable, float]) -> void:
	_stop()
	if not links.is_empty():
		cues[_start.bind(Stage.APPROACH)] = approach_lead

func play_contact(run: DungeonRun, finished_battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	if not enabled or _battle == null or finished_battle != _battle or result == null \
			or result.number != _expected_round:
		return
	var can_continue := run.battle == _battle and run.phase == DungeonRun.Phase.ROLL_INTENT
	_receipt = result if can_continue and result.hero_block_carried > 0 else null
	var has_strike := result.attacks.any(func(attack: Dictionary) -> bool: return _is_oath_attack(attack))
	if _receipt == null and not has_strike:
		_stop()
		return
	_result = result
	_intent = arena.get_node_or_null("ClashIntent") as Control
	_start(Stage.CONTACT)

func settle() -> void:
	_stop()
	_result = null
	_intent = null
	forecast_carry = 0
	links.clear()

func _start(next: Stage) -> void:
	stage = next
	elapsed = 0.0
	show()
	set_process(true)
	queue_redraw()

func _stop() -> void:
	stage = Stage.IDLE
	hide()
	set_process(false)

func _duration() -> float:
	match stage:
		Stage.APPROACH:
			return approach_lead
		Stage.CONTACT:
			return Arena.RECOIL_SECONDS + arena.impact_hold_seconds
	return glint_seconds

func _process(delta: float) -> void:
	if stage == Stage.PREVIEW and not arena.arrivals.is_empty():
		return
	elapsed += delta
	if elapsed >= _duration():
		_stop()
	else:
		queue_redraw()

func _draw() -> void:
	var progress := clampf(elapsed / _duration(), 0.0, 1.0)
	match stage:
		Stage.PREVIEW:
			if arena.arrivals.is_empty():
				_draw_links(progress)
				if forecast_carry > 0:
					strokes.rim(_metric_rect(carry_metrics, 0), progress, bronze)
		Stage.APPROACH:
			_draw_links(progress)
		Stage.CONTACT:
			_draw_contact(progress)
		Stage.RECEIVED:
			strokes.rim(_metric_rect(hero_metrics, -1), progress, bronze)

func _draw_links(time: float) -> void:
	var sources := {}
	for pair in links:
		if not sources.has(pair.x):
			sources[pair.x] = true
			var rect := _metric_rect(hero_metrics, -1) if pair.x == HERO_BLOCK else _card_art(pair.x)
			strokes.rim(rect, time * 1.65, bronze)
		var source := _metric_rect(hero_metrics, -1) if pair.x == HERO_BLOCK else _card_border(pair.x)
		var target := _card_border(pair.y)
		if source.has_area() and target.has_area():
			strokes.transfer(source, target, time, bronze, 19.0)
			strokes.edge(target, time * 1.9 - 0.86, bronze, false)

func _draw_contact(time: float) -> void:
	if _receipt != null:
		strokes.rim(_metric_rect(hero_metrics, -1), (time - 0.28) / 0.72, bronze)
	if not draw_contact or not is_instance_valid(_intent):
		return
	var picture := _local_rect(_intent.get_node("Picture"))
	var attacks := _result.attacks
	for order in attacks.size():
		if _is_oath_attack(attacks[order]):
			var progress := time * (1.0 + 0.82 * (attacks.size() - 1)) - 0.82 * order
			if progress >= 0.0 and progress < 1.0:
				_draw_strike(attacks[order], picture, progress)

func _draw_strike(attack: Dictionary, picture: Rect2, time: float) -> void:
	var charge: bool = attack.id == CHARGE
	var braced: bool = attack.oath_block > 0
	var axis := Vector2(1.0, 0.34) if charge else Vector2(0.82, -1.0)
	if attack.hp_lost > 0 or attack.blocked > 0:
		strokes.cut(picture, axis, time, charge or braced, attack.hp_lost > 0, steel)
	if attack.blocked > 0:
		strokes.sparks(picture.get_center(), time, 5, bronze)
	var source := _card_art(attack.index)
	if charge and _result.card_effects[attack.index].get("block", 0) > 0 and time >= 0.32:
		var brace := (time - 0.32) / 0.68
		var anchor := Vector2(source.end.x + 5.0, source.get_center().y + source.size.y * 0.18)
		strokes.shield(anchor, source.size.y * 0.78,
			smoothstep(0.0, 0.32, brace), brace, false, bronze)
	elif braced:
		strokes.rim(source, time, bronze)

func _card_border(index: int) -> Rect2:
	return _local_rect(arena.staged[index]) if index >= 0 and index < arena.staged.size() else Rect2()

func _card_art(index: int) -> Rect2:
	if index < 0 or index >= arena.staged.size():
		return Rect2()
	return _local_rect(arena.staged[index].get_node("Picture"))

func _metric_rect(row: Control, index: int) -> Rect2:
	if row == null or not row.is_visible_in_tree() or row.get_child_count() == 0:
		return Rect2()
	# У HUD поточний блок є останнім показником героя, перенесений — першим ефектом.
	var icon: Control = row.get_child(index).get_node("Content/Metric/Icon")
	return _local_rect(icon) if icon.is_visible_in_tree() else Rect2()

func _local_rect(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_rect()

static func _is_oath_attack(attack: Dictionary) -> bool:
	return attack.id == CHARGE or attack.id == OATH_STRIKE
