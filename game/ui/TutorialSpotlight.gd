class_name TutorialSpotlight
extends ColorRect

# Має збігатися з розміром масиву в TutorialSpotlight.gdshader.
const MAX_WINDOWS := 12

@export_range(0.0, 16.0, 1.0, "suffix:px") var padding := 6.0

@onready var mask_material := material as ShaderMaterial

var active_hint: StringName
var targets: Array[Control] = []
var popup_shade: ColorRect
var dismissed := false
var hint_visible := false
var _persistent := false
var windows := PackedVector4Array()

func _ready() -> void:
	windows.resize(MAX_WINDOWS)
	sync_visibility()

func present(hint: StringName, controls: Array[Control] = [], shade: ColorRect = null, persistent := false) -> void:
	if hint != active_hint:
		dismissed = false
	active_hint = hint
	targets = controls
	popup_shade = shade
	_persistent = persistent
	sync_visibility()

func set_hint_visible(shown: bool) -> void:
	hint_visible = shown
	sync_visibility()

func dismiss() -> void:
	if not _persistent and not active_hint.is_empty():
		dismissed = true
		sync_visibility()

func sync_visibility() -> void:
	var active := not active_hint.is_empty() and not dismissed
	visible = active and hint_visible and not targets.is_empty() and popup_shade == null
	if popup_shade != null:
		popup_shade.visible = active
	set_process(visible)
	set_process_input(visible or (active and popup_shade != null))
	if visible:
		update_windows()

func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event is InputEventKey \
			or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch):
		dismiss()

func _process(_delta: float) -> void:
	update_windows()

func update_windows() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var count := 0
	for target in targets:
		if not is_instance_valid(target) or not target.is_visible_in_tree():
			continue
		var transform := inverse * target.get_global_transform_with_canvas()
		var area := (transform * Rect2(Vector2.ZERO, target.size)).grow(padding)
		windows[count] = Vector4(area.position.x / size.x, area.position.y / size.y, area.end.x / size.x, area.end.y / size.y)
		count += 1
		if count == MAX_WINDOWS:
			break
	mask_material.set_shader_parameter("windows", windows)
	mask_material.set_shader_parameter("window_count", count)
	mask_material.set_shader_parameter("canvas_size", size)
