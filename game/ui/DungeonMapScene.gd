extends Control

signal action(key: String, value: Variant, revision: int)

const Lessons := preload("res://game/run/TutorialLessons.gd")
const PopupTextFit := preload("res://game/ui/PopupTextFit.gd")

@export var entrance_art: Texture2D
@export var cleared_art: Texture2D
@export var unknown_art: Texture2D

@onready var graph := %MapView as Control
@onready var heading: Label = %MapHeading
@onready var detail: Label = %MapGuide
@onready var progress: Label = %Progress
@onready var pause_slot: Control = %PauseSlot
@onready var room_title: Label = %RoomTitle
@onready var room_art: TextureRect = %RoomArt
@onready var confirm_button: Button = %EnterRoom
@onready var lesson_popup: Control = %LessonPopup
@onready var lesson_continue: Button = %LessonContinue

var buttons: Dictionary:
	get: return graph.buttons
var projection: Dictionary = {}
var enemy_portrait: Callable
var revision := -1
var selected_id := ""
var boss_confirmation := ""
var _snapshot: Dictionary
var _rooms: Dictionary = {}
var tutorial_lessons: Lessons
var _lesson_target := ""
var _lesson_key := &""

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		localize()

func present(snapshot: Dictionary, version: int) -> void:
	var opening := not visible
	show()
	_snapshot = snapshot
	if opening or revision != version:
		revision = version
		projection = snapshot.map
		_rooms.clear()
		for entry: Dictionary in projection.nodes:
			_rooms[entry.id] = entry
		if opening or not _rooms.has(selected_id):
			selected_id = ""
		graph.enemy_portrait = enemy_portrait
		graph.present(projection, opening)
		graph.select(selected_id)
		localize()
	else:
		localize_stats()

func deactivate() -> void:
	hide()
	boss_confirmation = ""
	graph.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED

func localize() -> void:
	heading.text = Localization.text("tutorial.maze_title" if projection.has("lesson_progress") else "maze.title")
	%Level.text = Localization.text("dungeon_map.level", {"level": 1})
	%CurrentRoom.text = Localization.text("maze.current", {"room": room_name(_rooms[projection.current_id])})
	%HeroHeading.text = Localization.text("dungeon_map.hero")
	%RoomHeading.text = Localization.text("dungeon_map.room")
	%LegendHeading.text = Localization.text("dungeon_map.legend")
	%LegendCurrent.text = Localization.text("dungeon_map.legend_current")
	%LegendFirst.text = Localization.text("dungeon_map.legend_first")
	%LegendSecond.text = Localization.text("dungeon_map.legend_second")
	%LegendUnknown.text = Localization.text("maze.room.unknown")
	var nervat_material: Material = buttons.values()[0].get_node("Nervat").material
	%LegendNervat.material = nervat_material
	%GuideNervat.material = nervat_material
	%MapSignText.text = Localization.text("tutorial.maze_nervat")
	%CenterMap.text = Localization.text("dungeon_map.center")
	%CenterMap.tooltip_text = Localization.text("dungeon_map.center_hint")
	for button: Button in [%ZoomIn, %ZoomOut]:
		var key := "dungeon_map.zoom_in" if button == %ZoomIn else "dungeon_map.zoom_out"
		button.tooltip_text = Localization.text(key)
		button.accessibility_name = button.tooltip_text
	%CancelEntry.text = Localization.text("menu.back")
	for id: String in buttons:
		var marker: Button = buttons[id]
		var entry: Dictionary = _rooms[id]
		var title := room_name(entry)
		if entry.get("content_group") == "event" and entry.has("enemy_id"):
			title += " · " + ContentText.title("enemy", entry.enemy_id)
		marker.tooltip_text = title + " · " + description(entry)
		marker.accessibility_name = marker.tooltip_text
	localize_stats()
	update_room()
	if lesson_popup.visible:
		localize_lesson()

func localize_stats() -> void:
	var character: Dictionary = _snapshot.character
	%HeroName.text = Localization.text(character.get("display_name", "dungeon_map.hero"))
	var path: String = character.get("portrait_path", "")
	%HeroPortrait.texture = load(path) as Texture2D if not path.is_empty() else null
	%HeroHP.text = Localization.text("dungeon_map.hp", {"hp": _snapshot.hp, "max": _snapshot.max_hp})
	%HeroBlight.text = Localization.text("dungeon_map.blight", {"count": _snapshot.blight})
	%HeroOath.text = Localization.text("dungeon_map.oath", {
		"oath": ContentText.title("oath", _snapshot.oath) if not _snapshot.oath.is_empty() else "—",
	})
	var explored: Dictionary = projection.get("lesson_progress", {"done": _snapshot.visited, "total": _snapshot.total})
	progress.text = Localization.text("tutorial.maze_progress", explored)

func room_name(entry: Dictionary) -> String:
	if entry.has("content_id"):
		return ContentText.title(entry.content_group, entry.content_id)
	if entry.has("kind"):
		return Localization.text("maze.room." + entry.kind)
	return Localization.text("maze.room.boss_hint" if entry.boss_hint else "maze.room.unknown")

func description(entry: Dictionary) -> String:
	var state := "maze.discovered"
	if entry.visited:
		state = "maze.resolved" if entry.resolved else "maze.unresolved"
	var result := Localization.text(state)
	if entry.get("revisit_due", false):
		result += " · " + Localization.text("maze.revisit_due")
	elif entry.has("revisit_enemy_id"):
		result += " · " + Localization.text("maze.revisit_enemy") + " · " + ContentText.title("enemy", entry.revisit_enemy_id)
	if entry.accessible:
		result += " · " + Localization.text("maze.accessible")
	elif entry.id != projection.current_id:
		result += " · " + Localization.text("tutorial.maze_distant")
	return result

func update_room() -> void:
	var entry: Dictionary = _rooms.get(selected_id, _rooms[projection.current_id])
	room_title.text = room_name(entry)
	%RoomType.text = Localization.text("maze.room." + entry.kind) if entry.has("kind") else ""
	%RoomState.text = description(entry)
	%RoomDescription.text = ""
	if entry.get("content_group") == "event" and entry.has("content_id"):
		%RoomDescription.text = ContentText.field("event", entry.content_id, "description")
	room_art.texture = room_illustration(entry)
	room_art.material = buttons[entry.id].get_node("Nervat").material if not entry.visited else null
	var confirming := not boss_confirmation.is_empty()
	var guide_key: String = "maze.boss_warning" if confirming else projection.get("lesson_hint", "dungeon_map.navigation")
	detail.text = Localization.text(guide_key, projection.get("lesson_progress", {}))
	%MapSignGuide.visible = guide_key == "tutorial.maze_enter"
	var move_key := "dungeon_map.return" if entry.visited else "dungeon_map.enter"
	confirm_button.text = Localization.text("maze.enter_boss" if confirming else move_key)
	confirm_button.disabled = not entry.accessible or lesson_popup.visible
	%CancelEntry.visible = confirming

func room_illustration(entry: Dictionary) -> Texture2D:
	if entry.get("content_group") == "event":
		var event := Registry.get_event(entry.content_id)
		return CatacombArt.texture(event.get("art_id", entry.content_id))
	if entry.get("kind") == "entrance":
		return entrance_art
	var enemy_id: String = entry.get("enemy_id", "")
	if not enemy_id.is_empty() and not entry.get("resolved", false):
		return enemy_portrait.call(enemy_id) if enemy_portrait.is_valid() else CatacombArt.texture(enemy_id)
	return cleared_art if entry.visited else unknown_art

func select_room(id: String) -> void:
	if not boss_confirmation.is_empty() or lesson_popup.visible or not _rooms.has(id):
		return
	selected_id = id
	graph.select(id)
	update_room()

func confirm_room(id: String) -> void:
	if get_tree().paused or lesson_popup.visible or not boss_confirmation.is_empty() or not _rooms.has(id):
		return
	select_room(id)
	confirm_entry()

func confirm_entry() -> void:
	if get_tree().paused or lesson_popup.visible:
		return
	var entry: Dictionary = _rooms.get(selected_id, {})
	if not entry.get("accessible", false):
		return
	var lesson := entry_lesson(entry)
	if not lesson.is_empty():
		_lesson_key = lesson
		_lesson_target = selected_id
		show_lesson()
	elif entry.boss_hint and boss_confirmation.is_empty():
		boss_confirmation = selected_id
		graph.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
		update_room()
	else:
		action.emit("move" if boss_confirmation.is_empty() else "confirm_boss_move", selected_id, revision)

func cancel_entry() -> bool:
	if boss_confirmation.is_empty():
		return false
	boss_confirmation = ""
	graph.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	update_room()
	return true

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused or lesson_popup.visible or not boss_confirmation.is_empty():
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo() and graph.has_marker_focus():
		get_viewport().set_input_as_handled()
		confirm_entry()

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused or get_viewport().gui_get_focus_owner() != null:
		return
	if not (event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev")
			or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		return
	var target := buttons.get(projection.get("current_id")) as Button
	if lesson_popup.visible:
		target = lesson_continue
	elif not boss_confirmation.is_empty():
		target = confirm_button
	if target != null:
		target.grab_focus()
		get_viewport().set_input_as_handled()

func zoom_in() -> void:
	graph.change_zoom(1.15)

func zoom_out() -> void:
	graph.change_zoom(1.0 / 1.15)

func center_map() -> void:
	graph.center_on_current()

func entry_lesson(entry: Dictionary) -> StringName:
	if tutorial_lessons == null:
		return &""
	if entry.get("revisit_due", false) and not tutorial_lessons.seen(Lessons.REVISIT_INTRO):
		return Lessons.REVISIT_INTRO
	if not entry.get("visited", false) and not tutorial_lessons.seen(Lessons.ROOM_INTRO):
		return Lessons.ROOM_INTRO
	return &""

func show_lesson() -> void:
	%MapContent.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	%MapContent.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	localize_lesson()
	lesson_popup.show()
	update_room()

func dismiss_lesson() -> void:
	if get_tree().paused or not lesson_popup.is_visible_in_tree():
		return
	var target := _lesson_target
	tutorial_lessons.mark(_lesson_key)
	_lesson_target = ""
	_lesson_key = &""
	lesson_popup.hide()
	%MapContent.mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED
	%MapContent.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	update_room()
	if not target.is_empty():
		action.emit("move", target, revision)

func localize_lesson() -> void:
	var lesson := "tutorial.dice_lesson" if _lesson_key == Lessons.ROOM_INTRO else "tutorial.revisit_lesson"
	%LessonTitle.text = Localization.text(lesson + "_title")
	%LessonBody.text = Localization.text(lesson + "_body")
	PopupTextFit.fit(%LessonBody, %LessonBody.custom_maximum_size.x)
	lesson_continue.text = Localization.text("tutorial.dice_lesson_enter")
