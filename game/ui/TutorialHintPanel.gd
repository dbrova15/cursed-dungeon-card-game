class_name TutorialHintPanel
extends Panel

const INLINE_ICON := "{hourglass}"

@export var combat_bounds: Control
@export var expanded_bounds: Control
@export_range(0, 9) var reading_order := 0
@export_range(12, 28, 1, "suffix:px") var inline_icon_size := 20

@onready var info: RichTextLabel = $Content/Info
@onready var order_badge: Label = $ReadingOrder

var inline_icon: Texture2D
var message: String:
	set(value):
		message = value
		display_message()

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
	visible = source.is_valid()
	inline_icon = illustration
	if visible:
		sync_bounds()
		BattleText.bind(self, &"message", source)
	else:
		BattleText.clear(self, &"message")

func display_message() -> void:
	info.clear()
	var segments := message.split(INLINE_ICON, true, 1)
	info.add_text(segments[0])
	if segments.size() > 1:
		if inline_icon != null:
			info.add_image(inline_icon, inline_icon_size, inline_icon_size, Color.WHITE, INLINE_ALIGNMENT_CENTER)
		info.add_text(segments[1])

func sync_bounds() -> void:
	var anchor := expanded_bounds if _use_expanded_bounds else combat_bounds
	var to_layer := get_canvas_transform().affine_inverse() * anchor.get_global_transform_with_canvas()
	var bounds := to_layer * Rect2(Vector2.ZERO, anchor.size)
	position = bounds.position
	size = bounds.size
