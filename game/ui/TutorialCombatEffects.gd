extends Control

const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const Arena := preload("res://game/ui/ArenaPlay.gd")
const GUARDIAN := "oathbearer"
const GUARD := "enemy_rotting_guard"
const GUARDED_STEP := "guarded_step"
const LAST_TURN := 3
const STRIKE_SPACING := 0.80

enum Stage { IDLE, PREVIEW, APPROACH, CONTACT }

@export var enabled := true
@export var shield_style: Impacts.ShieldStyle
@export_range(0.15, 0.6, 0.01, "suffix:s") var brace_seconds := 0.32
@export_range(0.3, 1.2, 0.05, "suffix:s") var glint_seconds := 0.65
@export_range(0, 20) var spark_count := 10
@export var brass := Color("f3bf73")
@export var steel := Color("e7edf0")
@export var stone_dust := Color("b69e7f")
@export var next_turn_values: Label

@onready var arena: Arena = get_parent()
@onready var strokes := Impacts.new(self, shield_style)

var draw_vow := true
var draw_contact := true
var stage := Stage.IDLE
var elapsed := 0.0
var exchange: DungeonBattle.TurnResult
var intent: Button
var vow_source := -1
var empowered_card := -1
var disruption := -1
var lunge_bonus := -1
var step_source := -1
var preview_cards: Array[int] = []

func _ready() -> void:
	clear()

func clear() -> void:
	_stop()
	exchange = null
	intent = null
	preview_cards.clear()
	_reset_links()

func _reset_links() -> void:
	vow_source = -1
	empowered_card = -1
	disruption = -1
	lunge_bonus = -1
	step_source = -1

func preview(run: DungeonRun, forecast: DungeonBattle.TurnResult) -> void:
	if not enabled or not run is TutorialRun or run.archetype_id != GUARDIAN \
			or not run.is_guard_lesson() or run.battle.enemy.id != GUARD or forecast.number > LAST_TURN:
		clear()
		return
	var previous_vow := Vector2i(vow_source, empowered_card)
	var previous_lunge := lunge_bonus
	var previous_disruption := disruption
	var previous_step := step_source
	# Під час швидкого викладання перші карти можуть ще летіти до столу.
	var pending := stage == Stage.PREVIEW and elapsed == 0.0
	exchange = forecast
	_find_links(forecast, not run.is_last_exchange())
	var vow_changed := previous_vow != Vector2i(vow_source, empowered_card)
	if not vow_changed and previous_lunge == lunge_bonus and previous_disruption == disruption \
			and previous_step == step_source:
		return
	preview_cards.clear()
	if empowered_card >= 0 and (pending or vow_changed):
		preview_cards.append(empowered_card)
	if lunge_bonus >= 0 and (pending or previous_lunge != lunge_bonus):
		preview_cards.append(lunge_bonus)
	if disruption >= 0 and (pending or previous_disruption != disruption):
		preview_cards.append(disruption)
	if step_source >= 0 and (pending or previous_step != step_source):
		preview_cards.append(step_source)
	if preview_cards.is_empty():
		_stop()
	else:
		_start(Stage.PREVIEW)

func _find_links(forecast: DungeonBattle.TurnResult, has_next_turn: bool) -> void:
	_reset_links()
	var pending_vow := -1
	for index in forecast.card_effects.size():
		var effect := forecast.card_effects[index]
		var attack: Dictionary = effect.get("attack", {})
		if effect.id == "vow":
			pending_vow = index
		if effect.id == GUARDED_STEP and step_source < 0 \
				and has_next_turn and forecast.continues and forecast.step_energy > 0:
			step_source = index
		if attack.get("empower", 0) > 0:
			vow_source = pending_vow
			empowered_card = index
		if attack.get("vs_block", 0) > 0:
			lunge_bonus = index
		if effect.get("disrupted", false):
			disruption = index

func prepare_contact(cues: Dictionary[Callable, float]) -> void:
	if exchange == null:
		return
	_stop()
	cues[_brace] = brace_seconds

func _brace() -> void:
	intent = arena.get_node("ClashIntent")
	_start(Stage.APPROACH)

func play_contact(result: DungeonBattle.TurnResult) -> void:
	if stage != Stage.APPROACH:
		return
	# Після контакту джерелом ефектів є виконаний обмін, включно зі зривом крізь блок.
	exchange = result
	_start(Stage.CONTACT)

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

func _process(delta: float) -> void:
	# Прогноз з’являється ще до того, як карта вилетіла з руки.
	if stage == Stage.PREVIEW and not arena.arrivals.is_empty():
		return
	elapsed += delta
	if stage == Stage.PREVIEW and elapsed >= glint_seconds:
		_stop()
	elif stage == Stage.CONTACT and elapsed >= _contact_seconds():
		clear()
	else:
		queue_redraw()

func _contact_seconds() -> float:
	return Arena.RECOIL_SECONDS + arena.impact_hold_seconds

func _draw() -> void:
	if exchange == null:
		return
	if stage == Stage.PREVIEW:
		if arena.arrivals.is_empty():
			var progress := elapsed / glint_seconds
			_draw_links(progress)
			_draw_step_bonus(progress)
		return
	if not is_instance_valid(intent):
		return
	var picture := _picture(intent)
	var seam := Vector2(picture.position.x - 13.0, picture.get_center().y)
	if stage == Stage.APPROACH:
		var progress := clampf(elapsed / brace_seconds, 0.0, 1.0)
		_draw_links(progress)
		if draw_contact and (exchange.hero_block_used > 0 or exchange.hero_block_after_response > 0):
			strokes.shield(seam, picture.size.y, progress, 0.0, false, brass)
		return
	if not draw_contact:
		return
	var time := elapsed / _contact_seconds()
	_draw_footfalls(time)
	_draw_defense(seam, picture.size.y, time)
	_draw_attacks(picture, time)
	if exchange.enemy_block_gained > 0:
		strokes.edge(Rect2(intent.position, intent.size * intent.scale), time, steel, true)

func _picture(card: Button) -> Rect2:
	return _local_rect(card.get_node("Picture"))

func _local_rect(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_rect()

func _draw_links(progress: float) -> void:
	if draw_vow and vow_source >= 0 and _highlight(empowered_card):
		strokes.medallion(_picture(arena.staged[vow_source]), progress * 1.6, brass)
		strokes.edge(_card_rect(vow_source), progress * 1.6, brass, true)
		strokes.edge(_card_rect(empowered_card), progress * 1.6 - 0.6, brass, false)
	if _highlight(lunge_bonus):
		strokes.edge(_card_rect(lunge_bonus), progress, steel, true)
	if _highlight(disruption):
		strokes.edge(_card_rect(disruption), progress, steel, false)

func _highlight(index: int) -> bool:
	return index >= 0 and (stage == Stage.APPROACH or index in preview_cards)

func _card_rect(index: int) -> Rect2:
	var card := arena.staged[index]
	return Rect2(card.position, card.size * card.scale)

func _draw_step_bonus(progress: float) -> void:
	if not _highlight(step_source):
		return
	strokes.edge(_card_rect(step_source), progress * 1.6, brass, true)
	if is_instance_valid(next_turn_values) and next_turn_values.is_visible_in_tree():
		strokes.energy_glint(_local_rect(next_turn_values), progress * 1.6 - 0.6, brass)

func _draw_footfalls(time: float) -> void:
	for index in exchange.card_effects.size():
		if exchange.card_effects[index].id == GUARDED_STEP:
			strokes.footfall(_picture(arena.staged[index]), time, stone_dust)

func _draw_defense(seam: Vector2, height: float, time: float) -> void:
	var blocked := exchange.hero_block_used > 0
	var wounded := exchange.hero_hp_lost > exchange.periodic_hero_hp
	if blocked or exchange.hero_block_after_response > 0:
		strokes.shield(seam, height, 1.0, time, wounded, brass, blocked)
	if blocked:
		strokes.sparks(seam + Vector2(0.16, -0.12) * height, time, spark_count, brass)
	if wounded:
		var origin := seam - Vector2(height * 0.58, 0.0)
		var delay := 0.2 if blocked else 0.0
		strokes.wound(origin, height, (time - delay) / (1.0 - delay))

func _draw_attacks(picture: Rect2, time: float) -> void:
	var count := exchange.attacks.size()
	for order in count:
		var attack := exchange.attacks[order]
		var effect := exchange.card_effects[attack.index]
		var interrupted: bool = effect.get("disrupted", false)
		if attack.hp_lost == 0 and attack.blocked == 0 and not interrupted:
			continue
		# Усі рухи мають уміститися у штатну віддачу й утримання карт.
		var delay := 0.12 if exchange.hero_block_used > 0 and count == 1 else 0.0
		var beat := (1.0 - delay) / (1.0 + STRIKE_SPACING * (count - 1))
		var progress := (time - delay) / beat - STRIKE_SPACING * order
		if progress < 0.0 or progress >= 1.0:
			continue
		var direction := Vector2(1.0, 0.78 if order % 2 == 0 else -0.78)
		if attack.id == "lunge":
			direction = Vector2(1.0, -0.18)
		if interrupted:
			direction = Vector2(1.0, -0.86)
		var heavy: bool = attack.empower > 0 or attack.vs_block > 0
		var tint := brass if attack.empower > 0 else steel
		strokes.cut(picture, direction, progress, heavy, attack.hp_lost > 0, tint)
		if interrupted:
			strokes.parry(picture, progress, steel)
		if interrupted or attack.blocked > 0 or heavy:
			strokes.sparks(picture.get_center(), progress, spark_count, brass)
