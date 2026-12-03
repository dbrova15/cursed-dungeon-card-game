extends CanvasLayer

signal requested

@onready var button: Button = $MenuButton
var slot: Control

func _ready() -> void:
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	button.accessibility_name = Localization.text("pause.title")
	button.tooltip_text = Localization.text("pause.tooltip")

func bind_slot(next: Control) -> void:
	if is_instance_valid(slot):
		slot.item_rect_changed.disconnect(sync_position)
	slot = next
	visible = slot != null
	if slot != null:
		slot.item_rect_changed.connect(sync_position)
		sync_position()

func sync_position() -> void:
	if is_instance_valid(slot):
		var rect := slot.get_global_rect()
		button.position = rect.position
		button.size = rect.size

func request() -> void:
	requested.emit()
