extends Control

signal action(key: String, value: Variant, revision: int)

const Marker := preload("res://game/ui/MazeMapMarker.tscn")
const MARKERS := {
	"entrance": "⌂", "enemy": "×", "event": "◆", "risky_event": "!",
	"recovery": "+", "boss": "✦",
}

@export_range(24, 100, 1, "suffix:px") var cell_spacing := 68.0
@export_range(16, 64, 1, "suffix:px") var marker_size := 45.0
@export var passage_color := Color("#a49672")
@export var current_color := Color("#f8d78b")
@export var available_color := Color("#f2dfac")
@export var visited_color := Color("#a89f8b")

@onready var canvas: Control = %MapCanvas
@onready var panel: PanelContainer = %MapPanel
@onready var open_button: Button = %OpenMap
@onready var close_button: Button = %CloseMap
@onready var confirm_button: Button = %ConfirmEntry
@onready var cancel_button: Button = %CancelEntry
@onready var heading: Label = %MapHeading
@onready var location: Label = %CurrentRoom
@onready var detail: Label = %MapDetail
@onready var lesson_popup: Control = %LessonPopup
@onready var lesson_continue: Button = %LessonContinue

var enemy_portrait: Callable
var projection: Dictionary = {}
var buttons: Dictionary = {}
var revision := -1
var selected_id := ""
var boss_confirmation := ""
var first_open := true
var hint_pending := true
var revisit_lesson_shown := false
var dice_lesson_shown := false
var dice_lesson_target := ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		localize()

func present(map: Dictionary, available: bool, version: int) -> void:
	if not available:
		hide()
		boss_confirmation = ""
		return
	var opening := not visible
	show()
	if opening or version != revision:
		projection = map
		revision = version
		var previous_focus := selected_id
		selected_id = projection.current_id
		rebuild_markers()
		if opening:
			hint_pending = first_open
			first_open = false
			open_map()
		elif projection.has("lesson_focus"):
			focus_map()
		elif is_instance_valid(buttons.get(previous_focus)):
			buttons[previous_focus].grab_focus()
		offer_revisit_lesson()

func offer_revisit_lesson() -> void:
	var progress: Dictionary = projection.get("lesson_progress", {})
	if revisit_lesson_shown or progress.is_empty() or progress.done != progress.total:
		return
	revisit_lesson_shown = true
	show_lesson()

func show_lesson() -> void:
	panel.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	panel.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	localize_lesson()
	lesson_popup.show()
	open_map()

func dismiss_lesson() -> void:
	var target := dice_lesson_target
	dice_lesson_target = ""
	lesson_popup.hide()
	panel.mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED
	panel.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	focus_map()
	if not target.is_empty():
		action.emit("move", target, revision)

func rebuild_markers() -> void:
	for child in canvas.get_children():
		canvas.remove_child(child)
		child.queue_free()
	buttons.clear()
	for entry: Dictionary in projection.nodes:
		var marker := Marker.instantiate() as Button
		set_marker_illustration(marker, entry)
		marker.pressed.connect(select_room.bind(entry))
		marker.focus_entered.connect(inspect_room.bind(entry))
		marker.mouse_entered.connect(inspect_room.bind(entry))
		canvas.add_child(marker)
		buttons[entry.id] = marker
	place_markers()
	localize()

func set_marker_illustration(marker: Button, entry: Dictionary) -> void:
	if not entry.visited:
		marker.get_node("Nervat").show()
		return
	var enemy_id: String = entry.get("enemy_id", "")
	var portrait: TextureRect = marker.get_node("Portrait")
	if not enemy_id.is_empty():
		portrait.texture = enemy_portrait.call(enemy_id) if enemy_portrait.is_valid() else CatacombArt.texture(enemy_id)
	elif entry.get("content_group", "") == "event":
		var event := Registry.get_event(entry.content_id)
		portrait.texture = CatacombArt.texture(event.get("art_id", entry.content_id))
	if portrait.texture != null:
		portrait.show()
	else:
		marker.text = MARKERS.get(entry.kind, "")
	marker.get_node("Completed").visible = entry.resolved and entry.kind != "entrance"
	marker.get_node("Revisit").visible = entry.get("revisit_due", false)
	portrait.get_node("DefeatedShade").visible = entry.resolved and not enemy_id.is_empty()

func place_markers() -> void:
	if projection.is_empty() or canvas.size.x <= 0 or canvas.size.y <= 0:
		return
	var low: Vector2i = projection.nodes[0].cell
	var high := low
	var player := low
	for node: Dictionary in projection.nodes:
		var cell: Vector2i = node.cell
		low = low.min(cell)
		high = high.max(cell)
		if node.id == projection.current_id:
			player = cell
	var span := Vector2(high - low + Vector2i.ONE)
	var step := minf(cell_spacing, minf(canvas.size.x / span.x, canvas.size.y / span.y))
	var half := Vector2.ONE * step / 2.0
	var origin := (canvas.size / 2.0 - Vector2(player - low) * step).clamp(half, canvas.size - span * step + half)
	var diameter := minf(marker_size, step * 0.82)
	for entry: Dictionary in projection.nodes:
		var marker: Button = buttons[entry.id]
		marker.size = Vector2.ONE * diameter
		marker.position = origin + Vector2(entry.cell - low) * step - marker.size / 2.0
	canvas.queue_redraw()

func draw_map() -> void:
	for edge: Array in projection.get("edges", []):
		var first: Button = buttons[edge[0]]
		var second: Button = buttons[edge[1]]
		canvas.draw_line(first.position + first.size / 2, second.position + second.size / 2, passage_color, 2.0, true)
	for node: Dictionary in projection.get("nodes", []):
		if node.accessible:
			var marker: Button = buttons[node.id]
			var underline := marker.position + Vector2(marker.size.x * 0.25, marker.size.y + 3)
			canvas.draw_line(underline, underline + Vector2(marker.size.x / 2, 0), available_color, 2.0, true)
	var current := buttons.get(projection.get("current_id")) as Button
	if current != null:
		canvas.draw_rect(Rect2(current.position, current.size).grow(4), current_color, false, 2)

func localize() -> void:
	heading.text = Localization.text("tutorial.maze_title" if projection.has("lesson_hint") else "maze.title")
	if projection.has("lesson_progress"):
		heading.text += " · " + Localization.text("tutorial.maze_progress", projection.lesson_progress)
	open_button.text = Localization.text("maze.open")
	close_button.text = Localization.text("maze.close")
	confirm_button.text = Localization.text("maze.enter_boss")
	cancel_button.text = Localization.text("menu.back")
	if lesson_popup.visible:
		localize_lesson()
	confirm_button.visible = not boss_confirmation.is_empty()
	cancel_button.visible = confirm_button.visible
	close_button.disabled = confirm_button.visible
	for entry: Dictionary in projection.get("nodes", []):
		var marker: Button = buttons[entry.id]
		var current: bool = entry.id == projection.current_id
		marker.tooltip_text = describe(entry)
		marker.accessibility_name = marker.tooltip_text
		marker.disabled = confirm_button.visible
		marker.self_modulate = current_color if current else (available_color if entry.accessible else visited_color)
		if current:
			location.text = Localization.text("maze.current", {"room": room_name(entry)})
	update_detail()

func localize_lesson() -> void:
	var dice := not dice_lesson_target.is_empty()
	var lesson := "tutorial.dice_lesson" if dice else "tutorial.revisit_lesson"
	%LessonTitle.text = Localization.text(lesson + "_title")
	%LessonBody.text = Localization.text(lesson + "_body")
	lesson_continue.text = Localization.text("tutorial.dice_lesson_enter" if dice else "maze.revisit_back_to_map")

func room_name(entry: Dictionary) -> String:
	if entry.has("content_id"):
		var title := ContentText.title(entry.content_group, entry.content_id)
		if entry.content_group == "event" and entry.has("enemy_id"):
			title += " · " + ContentText.title("enemy", entry.enemy_id)
		return title
	if entry.has("kind"):
		return Localization.text("maze.room." + entry.kind)
	return Localization.text("maze.room.boss_hint" if entry.boss_hint else "maze.room.unknown")

func describe(entry: Dictionary) -> String:
	var state := "maze.discovered"
	if entry.visited:
		state = "maze.resolved" if entry.resolved else "maze.unresolved"
	var description := Localization.text("maze.room_status", {"room": room_name(entry), "status": Localization.text(state)})
	if entry.get("revisit_due", false):
		description += " · " + Localization.text("maze.revisit_due")
	elif entry.has("revisit_enemy_id"):
		description += " · " + Localization.text("maze.revisit_enemy") + " · " + ContentText.title("enemy", entry.revisit_enemy_id)
	if entry.accessible:
		description += " · " + Localization.text("maze.accessible")
	elif projection.has("lesson_hint") and entry.id != projection.current_id:
		description += " · " + Localization.text("tutorial.maze_distant")
	return description

func update_detail() -> void:
	detail.text = ""
	if not boss_confirmation.is_empty():
		detail.text = Localization.text("maze.boss_warning")
	elif projection.has("lesson_hint"):
		detail.text = Localization.text(projection.lesson_hint, projection.lesson_progress)
		if not hint_pending and buttons.has(selected_id):
			detail.text += "\n" + buttons[selected_id].tooltip_text
	elif hint_pending:
		detail.text = Localization.text("maze.first_hint")
	elif buttons.has(selected_id):
		detail.text = buttons[selected_id].tooltip_text

func inspect_room(entry: Dictionary) -> void:
	if boss_confirmation.is_empty():
		selected_id = entry.id
		update_detail()

func select_room(entry: Dictionary) -> void:
	if get_tree().paused or lesson_popup.visible or not boss_confirmation.is_empty():
		return
	hint_pending = false
	inspect_room(entry)
	if not entry.accessible:
		return
	if not dice_lesson_shown and projection.has("lesson_progress"):
		dice_lesson_shown = true
		dice_lesson_target = entry.id
		show_lesson()
		return
	if entry.boss_hint:
		boss_confirmation = entry.id
		localize()
		confirm_button.grab_focus()
	else:
		action.emit("move", entry.id, revision)

func confirm_entry() -> void:
	if not boss_confirmation.is_empty():
		action.emit("confirm_boss_move", boss_confirmation, revision)

func cancel_entry() -> bool:
	if boss_confirmation.is_empty():
		return false
	var target := boss_confirmation
	boss_confirmation = ""
	localize()
	buttons[target].grab_focus()
	return true

func open_map() -> void:
	panel.show()
	open_button.hide()
	place_markers()
	focus_map()

func close_map() -> void:
	panel.hide()
	open_button.show()
	hint_pending = false
	open_button.grab_focus()

func focus_map() -> void:
	if lesson_popup.visible:
		lesson_continue.grab_focus()
	elif not panel.visible:
		open_button.grab_focus()
	elif not boss_confirmation.is_empty():
		confirm_button.grab_focus()
	elif buttons.has(projection.get("lesson_focus", "")):
		buttons[projection.lesson_focus].grab_focus()
	else:
		for entry: Dictionary in projection.get("nodes", []):
			if entry.accessible:
				buttons[entry.id].grab_focus()
				return
		close_button.grab_focus()
