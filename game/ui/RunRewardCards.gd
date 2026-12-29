extends HBoxContainer

signal action(key: String, value: Variant, version: int)
signal faces_shown
signal reveal_finished

const Card := preload("res://game/ui/CardView.tscn")
const CardBack := preload("res://game/ui/RewardCardBack.tscn")
const RewardSheen := preload("res://game/ui/RewardSheen.tscn")
const FACE_DOWN_OFFER_SIZE := 3
const FLIP_EDGE_SCALE := 0.03

@export_range(0.05, 0.4, 0.01, "suffix:s") var flip_half_seconds := 0.12

var active_run: DungeonRun
var offer_ids: Array[String] = []
var offer_room := ""
var revealed_reward := ""
var flip: Tween

func prepare(run: DungeonRun) -> void:
	var choosing_reward := run.phase == DungeonRun.Phase.REWARD \
		or (run.phase == DungeonRun.Phase.TARGET and run.selection_origin == DungeonRun.Phase.REWARD)
	if run != active_run or run.interaction_key() != offer_room or run.reward_ids != offer_ids or not choosing_reward:
		revealed_reward = ""
	active_run = run
	offer_room = run.interaction_key()
	offer_ids.assign(run.reward_ids)
	clear_cards()

func clear_cards() -> void:
	if flip != null:
		flip.kill()
		flip = null
	for column in get_children():
		remove_child(column)
		column.queue_free()

func render() -> void:
	for index in offer_ids.size():
		var id := offer_ids[index]
		var face_down := id != revealed_reward if blind_offer() else false
		if not active_run.rules.has("reward_positions") and has_revealed_reward():
			face_down = false
		add_reward(id, index + 1, face_down)

func blind_offer() -> bool:
	return active_run.rules.has("reward_positions") or offer_ids.size() == FACE_DOWN_OFFER_SIZE

func has_revealed_reward() -> bool:
	return not revealed_reward.is_empty()

func revealed_title() -> Callable:
	return ContentText.title.bind("reward", revealed_reward)

func revealed_description() -> Callable:
	return reward_description(revealed_reward)

func confirm_revealed_reward(version: int) -> void:
	if has_revealed_reward() and active_run.phase == DungeonRun.Phase.REWARD and version == active_run.revision:
		action.emit("reward", revealed_reward, version)

func focus_first_available() -> void:
	for column in get_children():
		var card := column.get_child(0) as Button
		if not card.disabled:
			card.grab_focus()
			return

func add_reward(id: String, offer_number: int, face_down: bool) -> void:
	var column := VBoxContainer.new()
	if not blind_offer():
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(column)
	var card := (CardBack if face_down else Card).instantiate() as Button
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(card)
	if has_revealed_reward():
		make_display_only(card)
	elif active_run.reward_available(id):
		card.pressed.connect(choose_reward.bind(id, active_run.revision))
	else:
		card.disabled = true
		card.focus_mode = Control.FOCUS_NONE
	if face_down:
		BattleText.message(card, "decision.face_down_reward", {"position": offer_number}, &"accessibility_name")
		return

	var reward := Registry.get_reward(id)
	var detail: Callable
	var title := ContentText.title.bind("reward", id)
	if reward.type == "active":
		var model := Registry.get_card(reward.effects.card)
		detail = reward_description(id)
		card.show_localized_card(model.id, title, detail, int(model.cost))
	else:
		var values := reward_values(reward.effects)
		detail = RunText.effect_summary.bind(values)
		card.show_localized_card(id, title, detail, -1, values)
	if has_revealed_reward():
		BattleText.clear(card, &"tooltip_text")
		if id == revealed_reward:
			card.toggle_mode = true
			card.set_pressed_no_signal(true)
			card.show_reward_highlight()
		return
	var summary := Label.new()
	BattleText.bind(summary, &"text", detail)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(summary)

func reward_description(id: String) -> Callable:
	var reward := Registry.get_reward(id)
	if reward.type == "active":
		return ContentText.field.bind("card", reward.effects.card, "description")
	return RunText.effect_summary.bind(reward_values(reward.effects))

func reward_values(effects: Dictionary) -> Dictionary:
	return RunChoices.effect_values(effects, active_run.hero, active_run.profile, active_run.difficulty, active_run.cards)

func choose_reward(id: String, version: int) -> void:
	if has_revealed_reward() or active_run.phase != DungeonRun.Phase.REWARD \
			or version != active_run.revision or not active_run.reward_available(id):
		return
	if not blind_offer():
		action.emit("reward", id, version)
		return
	revealed_reward = id
	flip = create_tween().set_parallel()
	for column in get_children():
		var card := column.get_child(0) as Button
		make_display_only(card)
		card.pivot_offset = card.size * 0.5
		flip.tween_property(card, "scale:x", FLIP_EDGE_SCALE, flip_half_seconds)
	flip.chain().tween_callback(unfold_faces)

func unfold_faces() -> void:
	flip = null
	clear_cards()
	render()
	var first_column := get_child(0)
	for column in get_children():
		column.modulate.a = 0.0
	# Дати контейнерам розмістити лицьові сторони перед розгортанням.
	await get_tree().process_frame
	if not is_instance_valid(first_column) or first_column.get_parent() != self:
		return
	flip = create_tween().set_parallel()
	flip.tween_callback(faces_shown.emit)
	for column in get_children():
		var card := column.get_child(0) as Button
		card.pivot_offset = card.size * 0.5
		card.scale.x = FLIP_EDGE_SCALE
		column.modulate.a = 1.0
		flip.tween_property(card, "scale:x", 1.0, flip_half_seconds)
		if card.button_pressed:
			card.add_child(RewardSheen.instantiate())
	flip.chain().tween_callback(reveal_finished.emit)

func make_display_only(card: Button) -> void:
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
