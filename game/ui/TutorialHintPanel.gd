class_name TutorialHintPanel
extends Panel

@export var combat_bounds: Control
@export var expanded_bounds: Control
@export_range(0, 9) var reading_order := 0

@onready var content: BoxContainer = $Content
@onready var info: Label = $Content/Info
@onready var icon: TextureRect = $Content/Icon
@onready var order_badge: Label = $ReadingOrder

var _use_expanded_bounds := false

func _ready() -> void:
	order_badge.visible = reading_order > 0
	order_badge.text = str(reading_order)
	combat_bounds.item_rect_changed.connect(sync_bounds)
	if expanded_bounds != null:
		expanded_bounds.item_rect_changed.connect(sync_bounds)
	sync_bounds()

func present(source: Callable, illustration: Texture2D = null, use_expanded_bounds := false) -> void:
	_use_expanded_bounds = use_expanded_bounds and expanded_bounds != null
	content.vertical = _use_expanded_bounds
	visible = source.is_valid()
	icon.texture = illustration
	icon.visible = visible and illustration != null
	if visible:
		sync_bounds()
		BattleText.bind(info, &"text", source)
	else:
		BattleText.clear(info)

func sync_bounds() -> void:
	var anchor := expanded_bounds if _use_expanded_bounds else combat_bounds
	var to_layer := get_canvas_transform().affine_inverse() * anchor.get_global_transform_with_canvas()
	var bounds := to_layer * Rect2(Vector2.ZERO, anchor.size)
	position = bounds.position
	size = bounds.size
