extends Button

const ART := "res://game/assets/art/catacombs/overgrown/%s.webp"
const CARD_THEME := preload("res://game/ui/Catacombs.tres")
var drag_payload: Dictionary = {}

func show_card(id: String, title: String, effect: String, cost: String) -> void:
	$Picture.texture = load(ART % id)
	$Name.text = title
	$Cost.text = cost
	var detail := String(Registry.get_card(id).get("tooltip", effect))
	tooltip_text = "%s\n%s" % [title, detail]

func _make_custom_tooltip(for_text: String) -> Object:
	var panel := PanelContainer.new()
	panel.theme = CARD_THEME
	panel.theme_type_variation = &"ChoiceFrame"
	var detail := Label.new()
	detail.custom_minimum_size.x = 265
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.text = for_text
	panel.add_child(detail)
	return panel

func _get_drag_data(_at_position: Vector2) -> Variant:
	if disabled or drag_payload.is_empty():
		return null
	var preview := Control.new()
	var copy := duplicate() as Button
	copy.position = -size * 0.5
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(copy)
	set_drag_preview(preview)
	return drag_payload
