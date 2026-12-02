extends Control

signal action(key: String, value: Variant, version: int)

const Card := preload("res://game/ui/CardView.tscn")
const Phase := DungeonRun.Phase

@export var event_descriptions: Dictionary[String, String] = {}
@export_range(28.0, 96.0) var choice_minimum_height := 54.0

@onready var panel: PanelContainer = $Panel
@onready var heading: Label = %Heading
@onready var event_body: HBoxContainer = %EventBody
@onready var event_art: TextureRect = %EventArt
@onready var event_description: Label = %Description
@onready var event_choices: VBoxContainer = %Choices
@onready var reward_hint: Label = %RewardHint
@onready var rewards := %RewardCards
@onready var target_hint: Label = %TargetHint
@onready var target_scroll: ScrollContainer = %TargetScroll
@onready var target_grid: GridContainer = %TargetGrid
@onready var target_column_limit := target_grid.columns
@onready var shortage_hint: Label = %ShortageHint
@onready var footer: HBoxContainer = %Footer
@onready var back: Button = %Back
@onready var confirm: Button = %Confirm

var selected: Array[int] = []
var version := 0
var target_limit := 0
var corruption_shortage := false

func covers(run: DungeonRun) -> bool:
	return run.phase in [Phase.EVENT, Phase.REWARD, Phase.TARGET]

func render(run: DungeonRun) -> void:
	visible = covers(run)
	version = run.revision
	selected.clear()
	for container in [event_choices, target_grid]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	rewards.clear_cards()
	if not visible:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	var diary_step := run.reward_source == "diary" and run.phase in [Phase.REWARD, Phase.TARGET]
	event_body.visible = run.phase == Phase.EVENT
	rewards.visible = run.phase == Phase.REWARD
	reward_hint.visible = rewards.visible or diary_step
	target_hint.visible = run.phase == Phase.TARGET
	footer.visible = target_hint.visible
	target_scroll.hide()
	shortage_hint.hide()
	if reward_hint.visible:
		reward_hint.text = diary_notice(run) if diary_step else "Бій виграно. Оберіть одну нагороду."
	var first: Button
	match run.phase:
		Phase.EVENT: first = render_event(run)
		Phase.REWARD:
			heading.text = Registry.get_event(run.current_room().id).name if diary_step else "Нагорода"
			first = rewards.render(run)
		Phase.TARGET: first = render_targets(run, diary_step)
	focus_mode = Control.FOCUS_CLICK if first == null else Control.FOCUS_NONE
	if first == null:
		grab_focus()
	else:
		first.grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action("ui_cancel"):
		get_viewport().set_input_as_handled()

func diary_notice(run: DungeonRun) -> String:
	var diary := Registry.get_event(run.current_room().id)
	var amount := RunChoices.corruption(diary.choices[diary.forced].effects, run.difficulty)
	var reading := "Прочитати обов’язково." if run.current_room().risky else "Щоденник прочитано."
	var notice := "%s Скверна +%d." % [reading, amount]
	if run.phase == Phase.REWARD:
		notice += " Оберіть одну нагороду."
	return notice

func render_event(run: DungeonRun) -> Button:
	var event := Registry.get_event(run.current_room().id)
	heading.text = event.name
	event_art.texture = CatacombArt.texture(event.get("art_id", event.id))
	event_description.text = event_descriptions.get(event.id, "")
	var first: Button
	for id in run.event_choice_ids():
		var choice: Dictionary = event.choices[id]
		var detail := RunChoices.describe(choice.effects, run.hero, run.profile, run.difficulty)
		var reason := RunChoices.unavailable(choice.effects, run.hero, run.cards, run.profile)
		if not reason.is_empty():
			detail += "\n" + reason
		var button := Button.new()
		button.text = "%s\n%s" % [choice.name, detail]
		button.custom_minimum_size.y = choice_minimum_height
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.disabled = not reason.is_empty()
		if button.disabled:
			button.focus_mode = Control.FOCUS_NONE
		elif first == null:
			first = button
		button.pressed.connect(action.emit.bind("event", id, version))
		event_choices.add_child(button)
	return first

func render_targets(run: DungeonRun, diary_step: bool) -> Button:
	heading.text = run.selection_name
	if run.selection_origin == Phase.EVENT or diary_step:
		heading.text = Registry.get_event(run.current_room().id).name
	target_hint.text = RunChoices.describe(run.selection_effects, run.hero, run.profile, run.difficulty)
	if diary_step:
		target_hint.text = "%s · %s" % [run.selection_name, target_hint.text]
	corruption_shortage = run.selection_effects.get("remove") == RunChoices.CORRUPTION
	back.visible = not run.selection_forced
	set_confirmation_available(corruption_shortage)
	confirm.text = "Погодитися" if corruption_shortage else "Видалити обране"
	var first: Button
	if corruption_shortage:
		var count := RunChoices.corruption_targets(run.cards, run.selection_effects).size()
		shortage_hint.text = "Запитана кількість карт Скверни — %d.\nМожна видалити — %d.\n\nПогоджуєтеся застосувати дію?" % [
			int(run.selection_effects.remove_max), count]
		shortage_hint.show()
		first = confirm
	else:
		first = render_card_grid(run)
	return back if back.visible else first

func render_card_grid(run: DungeonRun) -> Button:
	var candidates := RunChoices.candidates(run.cards, run.selection_effects)
	target_limit = mini(int(run.selection_effects.remove_max), mini(candidates.size(), run.cards.size() - 1))
	target_scroll.show()
	target_scroll.set_deferred("scroll_vertical", 0)
	var first_choice: Button
	for index in run.cards.size():
		var model := Registry.get_card(run.cards[index])
		var card := Card.instantiate() as Button
		target_grid.add_child(card)
		card.show_card(model.id, model.name, model.description, int(model.cost))
		card.toggle_mode = true
		card.disabled = index not in candidates
		if card.disabled:
			card.modulate = Color(0.57, 0.57, 0.57)
			card.focus_mode = Control.FOCUS_NONE
			card.tooltip_text += "\nЦю карту не можна видалити цією дією."
		else:
			if first_choice == null:
				first_choice = card
			card.toggled.connect(select_target.bind(index, card))
	fit_target_columns()
	return first_choice

func fit_target_columns() -> void:
	if not is_node_ready() or target_grid.get_child_count() == 0:
		return
	var card := target_grid.get_child(0) as Control
	var gap := target_grid.get_theme_constant("h_separation")
	var scrollbar := target_scroll.get_v_scroll_bar()
	var available_width := target_scroll.size.x - scrollbar.get_combined_minimum_size().x
	var columns := floori((available_width + gap) / (card.get_combined_minimum_size().x + gap))
	target_grid.columns = clampi(columns, 1, target_column_limit)

func select_target(on: bool, index: int, card: Button) -> void:
	if not on:
		selected.erase(index)
	elif selected.size() < target_limit:
		selected.append(index)
	else:
		card.set_pressed_no_signal(false)
	card.set_selection_highlight(card.button_pressed)
	set_confirmation_available(not selected.is_empty())

func set_confirmation_available(available: bool) -> void:
	confirm.disabled = not available
	confirm.focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE

func forward_reward(key: String, value: Variant, revision: int) -> void:
	action.emit(key, value, revision)

func confirm_targets() -> void:
	if corruption_shortage:
		action.emit("confirm_corruption", null, version)
	else:
		action.emit("target", selected.duplicate(), version)

func go_back() -> void:
	action.emit("back", null, version)
