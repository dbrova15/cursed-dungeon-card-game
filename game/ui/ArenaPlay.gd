extends Control

signal prepared(index: int, version: int)
signal returned(index: int, version: int)
signal contact
signal settled

const CARD := preload("res://game/ui/CardView.tscn")
const TABLE_SCALE := Vector2(0.88, 0.88)
const CARD_WIDTH := 115.0
const CARD_HEIGHT := 169.0
const CLASH_GAP := 9.0
const RECOIL_DISTANCE := 12.0
const RECOIL_SECONDS := 0.12

@export_range(0.1, 3.0) var arrival_seconds := 1.0
@export_range(0.1, 1.0, 0.001) var prepared_card_scale := 0.69913
@export_range(12.0, 64.0, 1.0) var landing_lift := 32.0
@export_range(0.2, 3.0) var approach_seconds := 1.0
@export_range(0.1, 1.0) var impact_hold_seconds := 0.24
@export_range(0.1, 3.0) var discard_seconds := 1.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var sword_swing_lead := 0.30
@export_range(0.0, 0.6, 0.01, "radians_as_degrees") var finishing_tilt := 0.26
@export var discard_target: Control
@export var card_play: AudioStreamPlayer
@export var sword_swing: AudioStreamPlayer

var enabled := false
var revision := 0
var staged: Array[Button] = []
var arrivals: Dictionary[Button, Tween] = {}
var arrival_columns: Dictionary[Button, Tween] = {}
var _finishing_intent := false
var _card_recoil: Array[Vector2] = []
var _enemy_recoil := Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var can_prepare := _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data())
		$DropHint.visible = can_prepare
		if can_prepare:
			card_play.play()
	elif what == NOTIFICATION_DRAG_END:
		$DropHint.hide()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return enabled and data is Dictionary and data.get("source") == self and data.get("revision") == revision

func _drop_data(at_position: Vector2, data: Variant) -> void:
	var previous_revision := revision
	var previous_count := staged.size()
	prepared.emit(data.index, revision)
	if revision != previous_revision and staged.size() == previous_count + 1:
		var card := staged.back() as Button
		var start_scale: Vector2 = data.get("scale", Vector2.ONE)
		launch_staged(at_position - card.size * start_scale * 0.5, start_scale)

func render(ids: Array[String], version: int, planning: bool, retain_row: bool = false) -> void:
	var appending := ids.size() == staged.size() + 1
	if not (enabled and planning and (appending or (retain_row and ids.size() == staged.size()))):
		stop_arrivals()
		for card in staged:
			remove_child(card)
			card.queue_free()
		staged.clear()
	revision = version
	enabled = planning
	var row: Vector2 = $PreparedRow.position
	var card_width := CARD_WIDTH * prepared_card_scale
	var y := row.y + CARD_HEIGHT * (TABLE_SCALE.y - prepared_card_scale)
	var span := card_width + CLASH_GAP
	var left := row.x - ((ids.size() - 1) * span + card_width) / 2.0
	for i in ids.size():
		if i == staged.size():
			var id := ids[i]
			var new_card := make_card(id, ContentText.title.bind("card", id), ContentText.field.bind("card", id, "description"), {}, true)
			new_card.pressed.connect(func(): returned.emit(staged.find(new_card), revision))
			staged.append(new_card)
		var card := staged[i]
		card.show_prepared_order(i + 1 if planning else 0)
		var destination := Vector2(left + span * i, y)
		if arrivals.has(card):
			aim_arrival(card, destination.x)
		else:
			card.position = destination
			card.scale = Vector2.ONE * prepared_card_scale

func fly_from_hand(origin: Vector2, start_scale: Vector2) -> void:
	card_play.play()
	launch_staged(get_global_transform().affine_inverse() * origin, start_scale)

func show_forecast(card_effects: Array[Dictionary]) -> void:
	for index in staged.size():
		staged[index].show_forecast(card_effects[index] if index < card_effects.size() else {})

func launch_staged(origin: Vector2, start_scale: Vector2) -> void:
	var card := staged.back() as Button
	var destination := card.position
	card.position = origin
	card.scale = start_scale
	land(card, destination)

func land(card: Button, destination: Vector2) -> void:
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_focus := card.focus_mode
	card.focus_mode = Control.FOCUS_NONE
	var glint := card.get_node("LandingGlint") as Control
	glint.hide()
	glint.modulate.a = 1.0
	var flight := create_tween()
	arrivals[card] = flight
	aim_arrival(card, destination.x)
	var ascent := arrival_seconds * 0.52
	var descent := arrival_seconds * 0.22
	var rebound := arrival_seconds * 0.10
	var settle := arrival_seconds - ascent - descent - rebound
	var target_scale := Vector2.ONE * prepared_card_scale
	flight.tween_property(card, "position:y", destination.y - landing_lift, ascent).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	flight.parallel().tween_property(card, "scale", target_scale, ascent)
	var contact_scale := target_scale * Vector2(1.0, 0.93)
	var contact_y := destination.y + card.size.y * (target_scale.y - contact_scale.y)
	flight.tween_property(card, "position:y", contact_y, descent).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.parallel().tween_property(card, "scale", contact_scale, descent).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_callback(glint.show)
	flight.tween_property(card, "position:y", destination.y - landing_lift * 0.18, rebound)
	flight.parallel().tween_property(card, "scale", target_scale, rebound)
	flight.tween_property(card, "position:y", destination.y, settle)
	flight.parallel().tween_property(glint, "modulate:a", 0.0, settle)
	flight.finished.connect(func():
		glint.hide()
		if enabled:
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			card.focus_mode = card_focus
		arrivals.erase(card)
	)

func aim_arrival(card: Button, destination_x: float) -> void:
	if arrival_columns.has(card):
		arrival_columns[card].kill()
	var remaining := maxf(0.0, arrival_seconds - arrivals[card].get_total_elapsed_time())
	var travel := create_tween()
	arrival_columns[card] = travel
	var slide := travel.tween_property(card, "position:x", destination_x, minf(remaining, arrival_seconds * 0.52))
	slide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel.finished.connect(func(): arrival_columns.erase(card))

func stop_arrivals() -> void:
	for flight in arrivals.values():
		flight.kill()
	arrivals.clear()
	for travel in arrival_columns.values():
		travel.kill()
	arrival_columns.clear()

func remove_returned_card(index: int) -> void:
	var card := staged.pop_at(index) as Button
	if arrivals.has(card):
		arrivals[card].kill()
		arrivals.erase(card)
	if arrival_columns.has(card):
		arrival_columns[card].kill()
		arrival_columns.erase(card)
	remove_child(card)
	card.queue_free()

func make_card(id: String, title: Callable, detail: Callable, effects: Dictionary, returnable: bool = false) -> Button:
	var card := CARD.instantiate() as Button
	add_child(card)
	card.scale = TABLE_SCALE
	card.show_localized_card(id, title, detail, -1, effects, returnable)
	return card

func resolve(art_id: String, title: String, intent: String, origin: Vector2, effects: Dictionary) -> void:
	await resolve_localized(art_id, func(): return title, func(): return intent, origin, effects)

func resolve_localized(art_id: String, title: Callable, intent: Callable, origin: Vector2,
		effects: Dictionary, play_swing := false, approach_cues: Dictionary[Callable, float] = {}) -> void:
	enabled = false
	_finishing_intent = false
	_card_recoil.clear()
	_enemy_recoil = Vector2.ZERO
	var enemy := make_card(art_id, title, intent, effects)
	enemy.name = "ClashIntent"
	enemy.position = origin
	enemy.scale = Vector2.ONE
	enemy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy.focus_mode = Control.FOCUS_NONE
	for card in staged:
		card.show_prepared_order(0)
		card.show_forecast({})
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.focus_mode = Control.FOCUS_NONE
	for flight in arrivals.values():
		if flight.is_running():
			await flight.finished

	var cards := staged.duplicate()
	cards.append(enemy)
	await approach_contact(cards, play_swing, approach_cues).finished
	contact.emit()
	await recoil_from_contact(cards, enemy).finished
	await discard_cards(cards, enemy if _finishing_intent else null).finished
	enemy.queue_free()
	settled.emit()

func approach_contact(cards: Array[Button], play_swing: bool, approach_cues: Dictionary[Callable, float]) -> Tween:
	var card_size := cards[0].size
	var gap_width := (cards.size() - 1) * CLASH_GAP
	var available_width := size.x - 2.0 * RECOIL_DISTANCE - gap_width
	var clash_scale := minf(TABLE_SCALE.x, available_width / (card_size.x * cards.size()))
	var scaled_size := card_size * clash_scale
	var span := scaled_size.x + CLASH_GAP
	var row_width := scaled_size.x * cards.size() + gap_width
	var impact: Vector2 = $Impact.position
	var first := impact - Vector2(row_width, scaled_size.y) * 0.5
	var approach := create_tween().set_parallel()
	approach.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var travel := approach_seconds - RECOIL_SECONDS
	if play_swing:
		approach.tween_callback(sword_swing.play).set_delay(maxf(0.0, travel - sword_swing_lead))
	for cue: Callable in approach_cues:
		approach.tween_callback(cue).set_delay(maxf(0.0, travel - approach_cues[cue]))
	for i in cards.size():
		approach.tween_property(cards[i], "position", first + Vector2(i * span, 0.0), travel)
		approach.tween_property(cards[i], "scale", Vector2.ONE * clash_scale, travel)
	return approach

func accent_recoil(card_offsets: Array[Vector2], enemy_offset: Vector2) -> void:
	_card_recoil.assign(card_offsets)
	_enemy_recoil = enemy_offset

func accent_finishing_intent() -> void:
	_finishing_intent = true

func recoil_from_contact(cards: Array[Button], enemy: Button) -> Tween:
	var recoil := create_tween().set_parallel()
	recoil.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for index in cards.size():
		var card := cards[index]
		var direction := 1.0 if card == enemy else -1.0
		var offset := _enemy_recoil if card == enemy else _card_recoil[index] if index < _card_recoil.size() else Vector2.ZERO
		var destination := card.position + Vector2(direction * RECOIL_DISTANCE, 0.0) + offset
		if card == enemy and _finishing_intent:
			card.pivot_offset = card.size * Vector2(0.5, 0.85)
			destination += Vector2(7.0, 10.0)
			recoil.tween_property(card, "rotation", finishing_tilt, RECOIL_SECONDS)
		recoil.tween_property(card, "position", destination, RECOIL_SECONDS)
	recoil.chain().tween_interval(impact_hold_seconds)
	return recoil

func discard_cards(cards: Array[Button], falling: Button = null) -> Tween:
	var discard := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var target := discard_target.get_global_rect()
	var disposal := get_global_transform().affine_inverse() * target.position
	for card in cards:
		discard.tween_property(card, "position", disposal, discard_seconds)
		discard.tween_property(card, "scale", target.size / card.size, discard_seconds)
		discard.tween_property(card, "modulate:a", 0.0, discard_seconds / 3.0).set_delay(discard_seconds * 2.0 / 3.0)
		if card == falling:
			discard.tween_property(card, "rotation", finishing_tilt * 2.6, discard_seconds * 0.43)
	return discard
