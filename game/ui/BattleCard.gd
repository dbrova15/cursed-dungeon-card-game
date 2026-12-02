extends Button

const APPROVED_ART := {
	"strike": preload("res://game/assets/art/catacombs/card_faces/strike.webp"),
	"defend": preload("res://game/assets/art/catacombs/card_faces/defend.webp"),
	"vow": preload("res://game/assets/art/catacombs/card_faces/vow.webp"),
}
const CARD_THEME := preload("res://game/ui/Catacombs.tres")
@export_range(8, 18, 1) var wrapped_title_size := 13
var drag_payload: Dictionary = {}
@onready var title_right_with_badge: float = $Name.offset_right
@onready var title_font_size: int = $Name.get_theme_font_size("font_size")

func show_card(id: String, title: String, detail: String, cost: int = -1, effects: Dictionary = {}, returnable: bool = false) -> void:
	var picture := $Picture as TextureRect
	picture.texture = APPROVED_ART.get(id)
	if picture.texture == null:
		picture.texture = CatacombArt.texture(id)
	var model := Registry.get_card(id) if effects.is_empty() else {}
	var unplayable: bool = model.get("card_type") == "corruption"
	$Footer/Effects.show_effects(model.get("effects", effects), unplayable)
	$Badge.visible = (cost >= 0 and not unplayable) or returnable
	$Badge/Return.visible = returnable
	$Badge/Diamond.visible = not returnable
	$Badge/Cost.visible = not returnable
	$Badge/Cost.text = str(cost)
	set_card_title(title)
	detail = model.get("tooltip", detail)
	tooltip_text = title if detail.is_empty() else "%s\n%s" % [title, detail]
	if returnable:
		tooltip_text += "\nКлацніть, щоб повернути карту в руку."

func set_card_title(title: String) -> void:
	var heading := $Name as Label
	heading.offset_right = title_right_with_badge if $Badge.visible else $Badge.offset_right
	var font := heading.get_theme_font("font")
	var single_line_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_font_size).x
	var font_size := title_font_size if single_line_width <= heading.size.x else mini(title_font_size, wrapped_title_size)
	heading.add_theme_font_size_override("font_size", font_size)
	heading.text = title

func set_selection_highlight(marked: bool) -> void:
	modulate = Color(1, 0.83, 0.55) if marked else Color.WHITE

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
	copy.position = -size * scale * 0.5
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(copy)
	set_drag_preview(preview)
	return drag_payload
