extends PanelContainer

const Turn := preload("res://game/ui/BattleJournalTurn.tscn")
const DETAIL_PREVIEW_HEIGHT := 56.0
const SCROLL_STEP := 24

@onready var heading: Label = $Column/Header/Heading
@onready var close: Button = $Column/Header/Close
@onready var scroll: ScrollContainer = $Column/History
@onready var notice: Label = $Column/History/Entries/Notice
@onready var rows: VBoxContainer = $Column/History/Entries/Turns
@onready var current: Label = $Column/History/Entries/Current
@onready var ending: Label = $Column/History/Entries/Ending

func reset() -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	scroll.scroll_vertical = 0

func present(battle: DungeonBattle, notices: Array[Dictionary], outcome: Dictionary) -> void:
	heading.text = Localization.text("journal.battle") + " · " + ContentText.title("enemy", battle.enemy.id)
	set_lines(notice, RunText.notices(notices) if not notices.is_empty() else "")
	for index in battle.turn_history.size():
		var row := turn_row(index)
		var result := battle.turn_history[index]
		var toggle: Button = row.get_node("Toggle")
		row.set_meta("summary", RunText.journal_turn_summary(result))
		row.get_node("Detail/Body").text = RunText.journal_turn_details(result, battle)
		update_row(toggle.button_pressed, row)
	update_focus_links()
	var current_effects := PackedStringArray()
	if battle.round_number > battle.turn_history.size():
		current_effects = RunText.turn_start_effects(battle.turn_start, battle.round_number, battle.modifier_sources)
	if current_effects.is_empty() and battle.turn_history.is_empty() and notices.is_empty():
		current_effects.append(Localization.text("journal.empty"))
	set_lines(current, "\n".join(current_effects))
	set_lines(ending, outcome_text(battle, outcome))

func turn_row(index: int) -> Control:
	if index < rows.get_child_count():
		return rows.get_child(index)
	var row := Turn.instantiate() as Control
	rows.add_child(row)
	var toggle: Button = row.get_node("Toggle")
	toggle.toggled.connect(toggle_turn.bind(row))
	toggle.gui_input.connect(scroll_details.bind(row))
	return row

func update_row(expanded: bool, row: Control) -> void:
	var summary: String = row.get_meta("summary")
	var toggle: Button = row.get_node("Toggle")
	toggle.text = ("▾  " if expanded else "▸  ") + summary
	toggle.accessibility_name = summary
	toggle.accessibility_description = Localization.text("journal.hide_details" if expanded else "journal.show_details")
	row.get_node("Detail").visible = expanded

func toggle_turn(expanded: bool, row: Control) -> void:
	update_row(expanded, row)
	if not expanded:
		return
	await get_tree().process_frame
	if not is_instance_valid(row) or not row.is_visible_in_tree() or not row.get_node("Toggle").button_pressed:
		return
	var heading_bottom: float = row.get_node("Toggle").get_global_rect().end.y
	var preview_bottom := minf(row.get_global_rect().end.y, heading_bottom + DETAIL_PREVIEW_HEIGHT)
	var difference := preview_bottom - scroll.get_global_rect().end.y
	if difference > 0:
		scroll.scroll_vertical += ceili(difference)

func scroll_details(event: InputEvent, row: Control) -> void:
	if not row.get_node("Toggle").button_pressed:
		return
	var viewport := scroll.get_global_rect()
	var bounds := row.get_global_rect()
	var step := 0
	if event.is_action_pressed("ui_down", true, true) and bounds.end.y > viewport.end.y + 1:
		step = mini(SCROLL_STEP, ceili(bounds.end.y - viewport.end.y))
	elif event.is_action_pressed("ui_up", true, true) and bounds.position.y < viewport.position.y - 1:
		step = -mini(SCROLL_STEP, ceili(viewport.position.y - bounds.position.y))
	if step != 0:
		scroll.scroll_vertical += step
		get_viewport().set_input_as_handled()

func update_focus_links() -> void:
	var buttons: Array[Button] = [close]
	for row in rows.get_children():
		buttons.append(row.get_node("Toggle"))
	for index in buttons.size():
		var control := buttons[index]
		var previous := buttons[posmod(index - 1, buttons.size())]
		var next := buttons[(index + 1) % buttons.size()]
		control.focus_previous = control.get_path_to(previous)
		control.focus_next = control.get_path_to(next)
		control.focus_neighbor_top = control.focus_previous
		control.focus_neighbor_bottom = control.focus_next
		control.focus_neighbor_left = NodePath(".")
		control.focus_neighbor_right = NodePath(".")

func set_lines(label: Label, text: String) -> void:
	label.text = text
	label.visible = not text.is_empty()

func outcome_text(battle: DungeonBattle, outcome: Dictionary) -> String:
	if outcome.is_empty():
		return ""
	var summary := Localization.quantity("journal.outcome", outcome.count, {
		"outcome": Localization.text("phase." + str(outcome.phase)), "hp": outcome.hp,
	})
	if outcome.phase == "won" and battle.enemy.get("boss", false):
		return Localization.text("hud.won") + "\n" + summary
	return summary
