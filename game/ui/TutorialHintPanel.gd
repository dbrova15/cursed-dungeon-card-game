class_name TutorialHintPanel
extends Panel

@export var combat_bounds: Control

@onready var info: Label = $Info

func _ready() -> void:
	combat_bounds.item_rect_changed.connect(sync_bounds)
	sync_bounds()

func present(source: Callable) -> void:
	visible = source.is_valid()
	if visible:
		sync_bounds()
		BattleText.bind(info, &"text", source)
	else:
		BattleText.clear(info)

func sync_bounds() -> void:
	var to_layer := get_canvas_transform().affine_inverse() * combat_bounds.get_global_transform_with_canvas()
	var bounds := to_layer * Rect2(Vector2.ZERO, combat_bounds.size)
	position = bounds.position
	size = bounds.size
