extends Control

signal action(key: String, value: Variant, version: int)

const Card := preload("res://game/ui/CardView.tscn")
const EventOption := preload("res://game/ui/RunEventOption.tscn")
const EventOptionView := preload("res://game/ui/RunEventOption.gd")
const Phase := DungeonRun.Phase

@export_range(28.0, 96.0) var choice_minimum_height := 54.0
@export_group("Tutorial Layout")
@export var tutorial_event_art_size := Vector2(300, 318)
@export var tutorial_diary_art_size := Vector2(274, 342)
@export_range(32, 100, 1, "suffix:px") var tutorial_reward_caption_height := 44.0

@onready var panel: PanelContainer = $Panel
@onready var standard_panel_layout := panel_layout(panel)
@onready var battle_reward_layout := panel_layout($BattleRewardBounds)
@onready var tutorial_event_layout := panel_layout($TutorialEventBounds)
@onready var tutorial_diary_reward_layout := panel_layout($TutorialDiaryRewardBounds)
@onready var tutorial_battle_reward_layout := panel_layout($TutorialBattleRewardBounds)
@onready var heading: Label = %Heading
@onready var event_body: HBoxContainer = %EventBody
@onready var event_art: TextureRect = %EventArt
@onready var event_tutorial_hint: Label = %EventTutorialHint
@onready var event_description: Label = %Description
@onready var event_choices: VBoxContainer = %Choices
@onready var forced_event: VBoxContainer = %ForcedEvent
@onready var forced_event_summary: Label = %ForcedEventSummary
@onready var forced_event_ok: Button = %ForcedEventOk
@onready var reward_hint: Label = %RewardHint
@onready var reward_body: VBoxContainer = %RewardBody
@onready var reward_header: ScrollContainer = %RewardHeader
@onready var diary_art: TextureRect = %DiaryArt
@onready var normal_event_art_size := event_art.custom_minimum_size
@onready var normal_diary_art_size := diary_art.custom_minimum_size
@onready var normal_reward_header_height := reward_header.custom_minimum_size.y
@onready var normal_event_confirm_alignment := forced_event_ok.size_flags_horizontal
@onready var rewards := %RewardCards
@onready var reward_result: VBoxContainer = %RewardResult
@onready var reward_details: VBoxContainer = %RewardDetails
@onready var reward_name: Label = %RewardName
@onready var reward_description: Label = %RewardDescription
@onready var reward_ok: Button = %RewardOk
@onready var diary_target_notice: Label = %DiaryTargetNotice
@onready var target_hint: Label = %TargetHint
@onready var target_scroll: ScrollContainer = %TargetScroll
@onready var target_grid: GridContainer = %TargetGrid
@onready var target_column_limit := target_grid.columns
@onready var footer: HBoxContainer = %Footer
@onready var back: Button = %Back
@onready var confirm: Button = %Confirm
@onready var reward_claim: AudioStreamPlayer = $RewardClaim

var selected: Array[int] = []
var version := 0
var target_limit := 0
var default_focus: Control
var _compact_reward := false

func covers(run: DungeonRun) -> bool:
	return run.phase in [Phase.EVENT, Phase.REWARD, Phase.TARGET]

func play_reward_claim() -> void:
	reward_claim.play()

func render(run: DungeonRun) -> void:
	visible = covers(run)
	version = run.revision
	default_focus = null
	selected.clear()
	for container in [event_choices, target_grid]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	rewards.prepare(run)
	reward_result.hide()
	reward_details.hide()
	if not visible:
		return
	BattleText.message(back, "menu.back")
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	var battle_reward := run.phase == Phase.REWARD and run.reward_source == "battle"
	var diary_step := run.reward_source == "diary" and run.phase in [Phase.REWARD, Phase.TARGET]
	var diary_event: bool = run.phase == Phase.EVENT and run.current_room().id == "forgotten_diary"
	var tutorial := run is TutorialRun
	_compact_reward = tutorial and run.phase == Phase.REWARD
	apply_panel_layout(lesson_panel_layout(run.phase, tutorial, battle_reward, diary_step))
	event_art.custom_minimum_size = tutorial_event_art_size if tutorial else normal_event_art_size
	diary_art.custom_minimum_size = tutorial_diary_art_size if tutorial else normal_diary_art_size
	forced_event_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if tutorial else normal_event_confirm_alignment
	reward_header.custom_minimum_size.y = tutorial_reward_caption_height if _compact_reward else normal_reward_header_height
	%RewardFooter.visible = not _compact_reward
	event_body.visible = run.phase == Phase.EVENT
	%EventFaces.hide()
	%EventComparison.hide()
	event_art.visible = not diary_event
	reward_body.visible = run.phase == Phase.REWARD
	diary_art.visible = diary_event or diary_step
	reward_hint.visible = reward_body.visible
	target_hint.visible = run.phase == Phase.TARGET
	diary_target_notice.visible = target_hint.visible and diary_step
	footer.visible = target_hint.visible
	target_scroll.hide()
	if diary_step:
		var notice := reward_hint if reward_body.visible else diary_target_notice
		BattleText.bind(notice, &"text", diary_notice_source(run))
	elif reward_body.visible:
		var prompt := "decision.battle_open_reward" if rewards.blind_offer() else "decision.battle_reward"
		if run is TutorialRun and run.lessons.first_reward_room == run.interaction_key():
			prompt = "tutorial.first_reward"
		BattleText.message(reward_hint, prompt)
	var first: Button
	match run.phase:
		Phase.EVENT: first = render_event(run)
		Phase.REWARD:
			if diary_step:
				render_event_context(run)
			else:
				BattleText.message(heading, "phase.reward")
			rewards.render()
			if rewards.has_revealed_reward():
				render_reward_result()
				first = reward_ok
		Phase.TARGET: first = render_targets(run, diary_step)
	fit_tutorial_reward_header()
	focus_mode = Control.FOCUS_CLICK if first == null else Control.FOCUS_NONE
	default_focus = self if first == null else first
	if not run is TutorialRun:
		restore_default_focus()

func lesson_panel_layout(phase: int, tutorial: bool, battle_reward: bool, diary: bool) -> Array[Vector2]:
	if tutorial:
		if phase == Phase.EVENT:
			return tutorial_event_layout
		if phase == Phase.REWARD:
			return tutorial_diary_reward_layout if diary else tutorial_battle_reward_layout
	return battle_reward_layout if battle_reward else standard_panel_layout

func fit_tutorial_reward_header() -> void:
	if not _compact_reward or not reward_body.is_visible_in_tree():
		return
	var caption: Control = reward_details if reward_details.visible else reward_hint
	reward_header.custom_minimum_size.y = clampf(caption.get_combined_minimum_size().y + 8.0,
		tutorial_reward_caption_height, normal_reward_header_height)

func panel_layout(control: Control) -> Array[Vector2]:
	var layout: Array[Vector2] = []
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		layout.append(Vector2(control.get_anchor(side), control.get_offset(side)))
	return layout

func apply_panel_layout(layout: Array[Vector2]) -> void:
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		panel.set_anchor_and_offset(side, layout[side].x, layout[side].y, true)

func restore_default_focus() -> void:
	if is_instance_valid(default_focus):
		default_focus.grab_focus()

func _gui_input(event: InputEvent) -> void:
	if not has_focus() or not reward_body.visible:
		return
	for direction in [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
		if event.is_action_pressed(direction, false, true):
			accept_event()
			rewards.focus_first_available()
			return

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton and footer.visible and back.visible:
		go_back()

func diary_notice_source(run: DungeonRun) -> Callable:
	var diary := Registry.get_event(run.current_room().id)
	var amount := RunChoices.corruption(diary.choices[diary.forced].effects, run.difficulty)
	var key := "decision.diary_required" if run.current_room().risky else "decision.diary_read"
	return diary_notice.bind(key, amount, run.phase == Phase.REWARD)

func diary_notice(key: String, amount: int, choosing_reward: bool) -> String:
	var notice := Localization.text(key, {"count": amount})
	if choosing_reward:
		var prompt := "decision.open_reward" if rewards.blind_offer() else "decision.choose_reward"
		notice += " " + Localization.text(prompt)
	return notice

func render_event_context(run: DungeonRun) -> Dictionary:
	var event := Registry.get_event(run.current_room().id)
	BattleText.bind(heading, &"text", ContentText.title.bind("event", event.id))
	var illustration := diary_art if diary_art.visible else event_art
	illustration.texture = CatacombArt.texture(event.get("art_id", event.id))
	return event

func render_event(run: DungeonRun) -> Button:
	var event := render_event_context(run)
	event_tutorial_hint.visible = run is TutorialRun and event.id in [TutorialRun.Lessons.OATH_HALL, TutorialRun.Lessons.DIARY]
	if event_tutorial_hint.visible:
		var face := run.maze.reveal_face()
		var key := "tutorial.oath_hall_choice" if event.id == TutorialRun.Lessons.OATH_HALL else "tutorial.regular_event_choice"
		BattleText.message(event_tutorial_hint, key, {"face": face})
		%EventFaces.present(face)
		%EventFaces.show()
		if run.lessons.comparison_event == StringName(event.id):
			BattleText.message(%EventComparison, "tutorial.event_compare")
			%EventComparison.show()
	var on_revisit: bool = run.maze != null and run.maze.is_revisiting()
	BattleText.bind(event_description, &"text", event_description_text.bind(event.id, on_revisit))
	forced_event.visible = run.needs_forced_event_confirmation()
	event_choices.visible = not forced_event.visible
	if forced_event.visible:
		BattleText.bind(forced_event_summary, &"text", forced_event_text.bind(run.forced_event_preview(event)))
		BattleText.message(forced_event_ok, "decision.ok")
		return forced_event_ok
	var first: Button
	for id in run.event_choice_ids():
		var choice: Dictionary = event.choices[id]
		var detail := effect_summary_source(choice.effects, run)
		var reason := RunChoices.unavailable(choice.effects, run.hero, run.cards, run.profile)
		var title := ContentText.choice.bind(event.id, id)
		var button: Button
		if event.id in ["bone_altar", "corridor"]:
			if event.id == "corridor" and id == "detour":
				detail = Localization.text.bind("decision.safe_detour")
			var option := EventOption.instantiate() as EventOptionView
			option.show_choice(title, detail, reason)
			button = option
		else:
			button = Button.new()
			if not reason.is_empty():
				detail = BattleText.join.bind(detail, RunText.reason.bind(reason))
			BattleText.bind(button, &"text", BattleText.join.bind(title, detail))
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

func event_description_text(event_id: String, on_revisit: bool) -> String:
	var description := ContentText.field("event", event_id, "description")
	if on_revisit:
		return Localization.text("maze.revisit_event_text") + "\n\n" + description
	return description

func forced_event_text(outcome: Dictionary) -> String:
	var text := Localization.text("decision.forced_event", {
		"choice": ContentText.choice(outcome.event_id, outcome.choice_id),
		"detail": RunText.effect_summary(outcome.values),
	})
	var reason := RunText.reason(outcome.cause)
	return text if reason.is_empty() else reason + "\n" + text

func confirm_forced_event() -> void:
	if forced_event.is_visible_in_tree():
		action.emit("confirm_event", null, version)

func render_targets(run: DungeonRun, diary_step: bool) -> Button:
	var selection_title := ContentText.title.bind("reward", run.selection_id)
	if run.selection_origin == Phase.EVENT:
		selection_title = ContentText.choice.bind(run.current_room().id, run.selection_id)
	if diary_step:
		render_event_context(run)
	elif run.selection_origin == Phase.EVENT:
		BattleText.bind(heading, &"text", ContentText.title.bind("event", run.current_room().id))
	else:
		BattleText.bind(heading, &"text", selection_title)
	var detail := effect_summary_source(run.selection_effects, run)
	if diary_step:
		detail = BattleText.join.bind(selection_title, detail, " · ")
	BattleText.bind(target_hint, &"text", detail)
	back.visible = not run.selection_forced
	if run.selection_origin == Phase.EVENT and run.current_room().id == "bone_altar":
		BattleText.message(target_hint, "decision.altar_target")
		BattleText.message(back, "decision.back_without_cost")
	set_confirmation_available(false)
	var confirmation := Localization.text.bind("decision.remove_selected")
	var price := RunChoices.cost(run.selection_effects, run.profile)
	if price > 0:
		var cost := Localization.text.bind("choice.hp_cost", {"hp": price})
		confirmation = BattleText.join.bind(confirmation, cost, " · ")
	BattleText.bind(confirm, &"text", confirmation)
	var first := render_card_grid(run)
	return back if back.visible else first

func effect_summary_source(effects: Dictionary, run: DungeonRun) -> Callable:
	return RunText.effect_summary.bind(RunChoices.effect_values(effects, run.hero, run.profile, run.difficulty, run.cards))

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
		card.show_localized_card(model.id, ContentText.title.bind("card", model.id), ContentText.field.bind("card", model.id, "description"), int(model.cost))
		card.toggle_mode = true
		card.disabled = index not in candidates
		if card.disabled:
			card.modulate = Color(0.57, 0.57, 0.57)
			card.focus_mode = Control.FOCUS_NONE
			BattleText.bind(card, &"tooltip_text", BattleText.join.bind(BattleText.source_for(card, &"tooltip_text"), Localization.text.bind("card.cannot_remove")))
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
	link_target_footer()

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
	link_target_footer()

func link_target_footer() -> void:
	back.focus_neighbor_top = NodePath()
	confirm.focus_neighbor_top = NodePath()
	var first: Button
	var last_in_column: Dictionary[int, Button] = {}
	for card: Button in target_grid.get_children():
		card.focus_neighbor_bottom = NodePath()
		if not card.disabled:
			if first == null:
				first = card
			last_in_column[card.get_index() % target_grid.columns] = card
	if first == null:
		return
	back.focus_neighbor_top = back.get_path_to(first)
	confirm.focus_neighbor_top = confirm.get_path_to(first)
	var destination := confirm if not confirm.disabled else back if back.visible else null
	if destination != null:
		for card in last_in_column.values():
			card.focus_neighbor_bottom = card.get_path_to(destination)

func forward_reward(key: String, value: Variant, revision: int) -> void:
	action.emit(key, value, revision)

func render_reward_result() -> void:
	reward_hint.hide()
	BattleText.bind(reward_name, &"text", rewards.revealed_title())
	BattleText.bind(reward_description, &"text", rewards.revealed_description())
	BattleText.message(reward_ok, "decision.confirm_reward")
	reward_details.show()
	%RewardFooter.show()
	reward_header.scroll_vertical = 0
	reward_result.show()
	fit_tutorial_reward_header()

func finish_reward_reveal() -> void:
	render_reward_result()
	focus_mode = Control.FOCUS_NONE
	default_focus = reward_ok
	reward_ok.grab_focus()

func confirm_reward() -> void:
	if reward_result.is_visible_in_tree():
		rewards.confirm_revealed_reward(version)

func confirm_targets() -> void:
	action.emit("target", selected.duplicate(), version)

func go_back() -> void:
	action.emit("back", null, version)
