extends Node

const STICK_DEADZONE := 0.5

var _focus_hidden := true

func _ready() -> void:
	var viewport := get_viewport()
	viewport.gui_focus_changed.connect(_on_focus_changed)
	var control := viewport.gui_get_focus_owner()
	if control != null:
		_on_focus_changed(control)

func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		_set_focus_hidden(true)
	elif ((event is InputEventKey or event is InputEventJoypadButton) and event.pressed) \
			or (event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_DEADZONE):
		_set_focus_hidden(false)

func _set_focus_hidden(hidden: bool) -> void:
	if _focus_hidden == hidden:
		return
	_focus_hidden = hidden
	var control := get_viewport().gui_get_focus_owner()
	if control != null and get_parent().is_ancestor_of(control):
		control.grab_focus(hidden)

func _on_focus_changed(control: Control) -> void:
	# Зберігаємо прихований фокус і тоді, коли панель сама призначає його кнопці.
	if _focus_hidden and control.has_focus(true) and get_parent().is_ancestor_of(control):
		control.grab_focus(true)
