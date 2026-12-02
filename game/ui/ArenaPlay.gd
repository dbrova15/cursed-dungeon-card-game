extends Control

signal prepared(index: int, version: int)
signal returned(index: int, version: int)
signal contact
signal settled

const CARD := preload("res://game/ui/CardView.tscn")
const TABLE_SCALE := Vector2(0.88, 0.88)

@export_range(0.1, 2.0) var approach_seconds := 0.34
@export_range(0.1, 2.0) var discard_seconds := 0.31
var enabled := false
var revision := 0
var staged: Array[Button] = []
var animation: Tween

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		$DropHint.visible = _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data())
	elif what == NOTIFICATION_DRAG_END:
		$DropHint.hide()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return enabled and data is Dictionary and data.get("source") == self and data.get("revision") == revision

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	prepared.emit(data.index, revision)

func render(ids: Array[String], version: int, planning: bool) -> void:
	for card in staged:
		remove_child(card)
		card.queue_free()
	staged.clear()
	revision = version
	enabled = planning
	var y := 15.0
	var span := 111.0
	var left := (size.x - (ids.size() - 1) * span - 101.2) / 2.0
	for i in ids.size():
		var id := ids[i]
		var model := Registry.get_card(id)
		var card := make_card(id, model.name, model.description, "↶")
		card.position = Vector2(left + span * i, y)
		card.pressed.connect(returned.emit.bind(i, revision))
		staged.append(card)

func make_card(id: String, title: String, effect: String, cost: String) -> Button:
	var card := CARD.instantiate() as Button
	add_child(card)
	card.scale = TABLE_SCALE
	card.show_card(id, title, effect, cost)
	return card

func resolve(art_id: String, title: String, intent: String, origin: Vector2) -> void:
	enabled = false
	var enemy := make_card(art_id, title, intent, "")
	enemy.position = origin
	enemy.scale = Vector2.ONE
	enemy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var impact: Vector2 = $Impact.position
	var disposal: Vector2 = $Discard.position
	animation = create_tween().set_parallel()
	animation.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	animation.tween_property(enemy, "position", impact + Vector2(26, -56), approach_seconds)
	animation.tween_property(enemy, "scale", TABLE_SCALE, approach_seconds)
	for i in staged.size():
		var card := staged[i]
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		animation.tween_property(card, "position", impact + Vector2(-77 - i * 42, -54 + i * 5), approach_seconds)
	await animation.finished
	contact.emit()
	animation = create_tween().set_parallel()
	animation.tween_property(enemy, "position", impact + Vector2(51, -68), 0.12)
	for i in staged.size():
		animation.tween_property(staged[i], "position", impact + Vector2(-102 - i * 15, -37 + i * 8), 0.12)
	await animation.finished
	animation = create_tween().set_parallel()
	for card in staged + [enemy]:
		animation.tween_property(card, "position", disposal, discard_seconds)
		animation.tween_property(card, "modulate:a", 0.0, discard_seconds)
	await animation.finished
	enemy.queue_free()
	settled.emit()
