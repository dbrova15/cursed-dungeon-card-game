extends HBoxContainer

const ROOM_CAPTIONS := ["tutorial.die_enemy_label", "maze.room.event", "maze.room.risky_event"]
const REVISIT_CAPTIONS := ["tutorial.die_unchanged", "tutorial.die_enemy_label", "maze.room.event"]

@export var selected_style: StyleBox
@export var idle_style: StyleBox
@export var selected_color := Color.WHITE
@export var idle_color := Color.DIM_GRAY

var _face := 0
var _revisit := false

func present(face: int, revisit := false) -> void:
	_face = face
	_revisit = revisit
	_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _face > 0:
		_refresh()

func _refresh() -> void:
	var selected := 0 if _face <= 3 else (1 if _face <= 5 else 2)
	var captions := REVISIT_CAPTIONS if _revisit else ROOM_CAPTIONS
	for index in get_child_count():
		var group := get_child(index) as PanelContainer
		var faces := group.get_node("Content/Faces") as Label
		var caption := group.get_node("Content/Caption") as Label
		var highlighted := index == selected
		var color := selected_color if highlighted else idle_color
		group.add_theme_stylebox_override("panel", selected_style if highlighted else idle_style)
		faces.add_theme_color_override("font_color", color)
		caption.add_theme_color_override("font_color", color)
		caption.text = Localization.text(captions[index])
