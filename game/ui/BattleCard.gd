extends Button

const APPROVED_ART := {
	"strike": preload("res://game/assets/art/catacombs/card_faces/strike.webp"),
	"defend": preload("res://game/assets/art/catacombs/card_faces/defend.webp"),
	"vow": preload("res://game/assets/art/catacombs/card_faces/vow.webp"),
}
const CARD_THEME := preload("res://game/ui/Catacombs.tres")
const COUNTERSTRIKE_ID := "lab_counterstrike"
const CARDS_WITH_LOWERED_COST := ["forbidden_technique", "lab_injuring_strike", COUNTERSTRIKE_ID]
const V13_HERO_CARD_IDS := [
	COUNTERSTRIKE_ID, "lab_decisive_charge", "lab_injuring_strike", "lab_break_stance",
	"lab_deep_cut", "lab_interrupting_strike", "lab_piercing_strike",
]
@export_range(8, 18, 1) var wrapped_title_size := 13
@export_range(0, 18, 1) var effect_caption_font_size := 0
@export_range(8, 18, 1) var mixed_forecast_font_size := 12
@export_range(0, 20, 1) var attack_total_extension := 0
@export var mulligan_free_style: StyleBox
@export var mulligan_paid_style: StyleBox
@export var borderless_cost_style: StyleBox
@export_range(0.0, 12.0, 1.0, "suffix:px") var lowered_cost_offset := 8.0
## Кадрування для рамки карти. У каталозі залишається повна ілюстрація.
@export var artwork_crops: Dictionary[String, AtlasTexture]
@export_group("Full Card Artwork")
@export var full_art_card_ids: PackedStringArray
@export var full_art_title_offsets := Vector2.ZERO
@export var full_art_picture_top := 0.0
@export var full_art_badge_lift := 0.0
@export var full_art_footer_tops: Dictionary[String, float]
var drag_payload: Dictionary = {}
var base_inspection: Callable
var gives_block := false
var prepared_order := 0
@onready var badge: Panel = $Badge
@onready var normal_badge_style := badge.get_theme_stylebox("panel")
@onready var normal_badge_y := badge.position.y
@onready var title_right_with_badge: float = $Name.offset_right
@onready var title_font_size: int = $Name.get_theme_font_size("font_size")
@onready var title_vertical_alignment: VerticalAlignment = $Name.vertical_alignment
@onready var picture_bottom: float = $Picture.offset_bottom
@onready var footer_top: float = $Footer.offset_top
@onready var effects_bottom: float = $Footer/Effects.offset_bottom
@onready var title_offsets := Vector2($Name.offset_top, $Name.offset_bottom)
@onready var title_rule_top: float = $TitleRule.position.y
@onready var picture_top: float = $Picture.offset_top
@onready var picture_stretch: TextureRect.StretchMode = $Picture.stretch_mode
@onready var forecast_damage: Label = $Forecast/Metrics/Damage
@onready var forecast_empower: HBoxContainer = $Forecast/Metrics/Empower
@onready var forecast_block: HBoxContainer = $Forecast/Metrics/Block
@onready var forecast_block_value: Label = $Forecast/Metrics/Block/Value
@onready var forecast_damage_font_size := forecast_damage.get_theme_font_size("font_size")
@onready var forecast_block_font_size := forecast_block_value.get_theme_font_size("font_size")

func _ready() -> void:
	if effect_caption_font_size > 0:
		$Footer/Effects.caption_font_size = effect_caption_font_size

func show_card(id: String, title: String, detail: String, cost: int = -1, effects: Dictionary = {}, returnable: bool = false) -> void:
	var picture := $Picture as TextureRect
	var crop := artwork_crops.get(id) as AtlasTexture
	picture.texture = crop if crop != null else card_art(id)
	var model := Registry.get_card(id) if effects.is_empty() else {}
	var unplayable: bool = model.get("card_type") == "corruption"
	var card_effects: Dictionary = model.get("effects", effects)
	gives_block = int(card_effects.get("block", 0)) > 0
	var show_full_art := id in full_art_card_ids
	update_art_layout(show_full_art)
	display_effects(id, card_effects, unplayable, show_full_art)
	$Badge.visible = (cost >= 0 and not unplayable) or returnable
	prepared_order = 0
	$PreparedOrder.hide()
	$RewardHighlight.hide()
	$Badge/Return.visible = returnable
	$Badge/Diamond.visible = not returnable
	$Badge/Cost.visible = not returnable
	$Badge/Cost.text = str(cost)
	var shows_cost := badge.visible and not returnable
	var lowered_cost := shows_cost and id in CARDS_WITH_LOWERED_COST
	update_cost_badge(shows_cost, lowered_cost, show_full_art)
	set_card_title(title, lowered_cost)
	if model.has("tooltip") or V13_HERO_CARD_IDS.has(id):
		detail = ContentText.field("card", id, "tooltip")
	BattleText.clear(self, &"tooltip_text")
	tooltip_text = title if detail.is_empty() else "%s\n%s" % [title, detail]
	if returnable:
		tooltip_text += "\n" + Localization.text("card.return")

func update_art_layout(show_full_art: bool) -> void:
	var offsets := full_art_title_offsets if show_full_art else title_offsets
	$Name.offset_top = offsets.x
	$Name.offset_bottom = offsets.y
	$TitleRule.position.y = offsets.y + 1.0 if show_full_art else title_rule_top
	$Picture.offset_top = full_art_picture_top if show_full_art else picture_top
	$Picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if show_full_art else picture_stretch

func update_cost_badge(shows_cost: bool, lowered: bool, show_full_art: bool) -> void:
	var shift := lowered_cost_offset if lowered else 0.0
	if show_full_art:
		shift -= full_art_badge_lift
	badge.position.y = normal_badge_y + shift
	var style := borderless_cost_style if shows_cost else normal_badge_style
	badge.add_theme_stylebox_override("panel", style)

func display_effects(id: String, effects: Dictionary, unplayable: bool, show_full_art: bool) -> void:
	var bonus := int(effects.get("vs_attack", 0)) if id == COUNTERSTRIKE_ID else 0
	var show_total := bonus > 0
	if show_total:
		BattleText.message($Footer/AttackTotal/Condition, "effect.damage_against_attack")
		$Footer/AttackTotal/Damage/Value.text = str(int(effects.get("damage", 0)) + bonus)
		effects = effects.duplicate()
		effects.erase("vs_attack")
	var required_height: float = $Footer/Effects.show_effects(effects, unplayable, id)
	var rule: ColorRect = $Footer/AttackTotalRule
	var row_bottom := rule.offset_top if show_total else effects_bottom
	var target_top: float = full_art_footer_tops.get(id, footer_top) if show_full_art else footer_top
	var normal_height: float = $Footer.offset_bottom - target_top + row_bottom - $Footer/Effects.offset_top
	var minimum_extension := float(attack_total_extension) if show_total else 0.0
	var extension := maxf(minimum_extension, required_height - normal_height)
	$Footer.offset_top = target_top - extension
	$Picture.offset_bottom = $Footer.offset_top - 1.0 if show_full_art else picture_bottom - extension
	$Footer/Effects.offset_bottom = row_bottom
	rule.visible = show_total
	$Footer/AttackTotal.visible = show_total

static func card_art(id: String) -> Texture2D:
	var approved := APPROVED_ART.get(id) as Texture2D
	return approved if approved != null else CatacombArt.texture(id)

func set_card_title(title: String, lowered_cost: bool) -> void:
	var heading := $Name as Label
	heading.offset_right = title_right_with_badge if badge.visible else badge.offset_right
	BattleText.clear(heading)
	heading.vertical_alignment = title_vertical_alignment
	heading.set_meta(BattleText.TITLE_SIZES, Vector2i(title_font_size, wrapped_title_size))
	if lowered_cost:
		heading.set_meta(BattleText.TITLE_WITH_LOWERED_COST, title_vertical_alignment)
	else:
		heading.remove_meta(BattleText.TITLE_WITH_LOWERED_COST)
	BattleText.fit_card_title(heading, title)
	heading.text = title

func show_localized_card(id: String, title: Callable, detail: Callable, cost: int = -1, effects: Dictionary = {}, returnable: bool = false) -> void:
	show_card(id, title.call(), detail.call(), cost, effects, returnable)
	if effects.is_empty() and (Registry.get_card(id).has("tooltip") or V13_HERO_CARD_IDS.has(id)):
		detail = ContentText.field.bind("card", id, "tooltip")
	BattleText.bind($Name, &"text", title)
	var tooltip := BattleText.join.bind(title, detail)
	if returnable:
		tooltip = BattleText.join.bind(tooltip, Localization.text.bind("card.return"))
	BattleText.bind(self, &"tooltip_text", tooltip)
	base_inspection = tooltip

func show_mulligan_price(cost: int, limited: bool = false) -> void:
	var key := "hud.mulligan_card_free"
	if limited:
		key = "hud.mulligan_card_limit"
	elif cost > 0:
		key = "hud.mulligan_card_paid"
	var badge := $MulliganPrice as Panel
	badge.add_theme_stylebox_override("panel", mulligan_paid_style if cost > 0 and not limited else mulligan_free_style)
	badge.show()
	var caption := Localization.text.bind(key, {"cost": cost})
	BattleText.bind($MulliganPrice/Caption, &"text", caption)
	BattleText.bind(self, &"tooltip_text", BattleText.join.bind(base_inspection, caption))

func show_prepared_order(order: int) -> void:
	prepared_order = order
	$Badge.hide()
	$PreparedOrder.visible = order > 0
	$PreparedOrder/Value.text = str(order) if order > 0 else ""
	var heading := $Name as Label
	heading.offset_right = badge.offset_right
	heading.vertical_alignment = title_vertical_alignment
	heading.remove_meta(BattleText.TITLE_WITH_LOWERED_COST)
	BattleText.fit_card_title(heading, heading.text)

func show_forecast(report: Dictionary) -> void:
	var attack: Dictionary = report.get("attack", {})
	forecast_damage.visible = not attack.is_empty()
	var attack_bonus := (int(attack.get("empower", 0))
		+ int(attack.get("vs_block", 0)) + int(attack.get("oath_block", 0)))
	forecast_empower.visible = attack_bonus > 0
	if forecast_empower.visible:
		$Forecast/Metrics/Empower/Value.text = "+%d" % attack_bonus
	forecast_block.visible = gives_block and report.has("block")
	var mixed_forecast := forecast_empower.visible and forecast_block.visible
	forecast_damage.add_theme_font_size_override("font_size",
		mixed_forecast_font_size if mixed_forecast else forecast_damage_font_size)
	forecast_block_value.add_theme_font_size_override("font_size",
		mixed_forecast_font_size if mixed_forecast else forecast_block_font_size)
	$Forecast.visible = forecast_damage.visible or forecast_block.visible
	var inspection := base_inspection
	if prepared_order > 0:
		inspection = BattleText.join.bind(inspection, Localization.text.bind("planning.card_order", {"order": prepared_order}))
	if forecast_damage.visible:
		forecast_damage.text = "→ %d HP" % attack.hp_lost
		inspection = BattleText.join.bind(inspection, RunText.attack_preview.bind(attack))
	if forecast_block.visible:
		forecast_block_value.text = "+%d" % report.block
		inspection = BattleText.join.bind(inspection, Localization.text.bind("forecast.card_block", {"value": report.block}))
	BattleText.bind(self, &"tooltip_text", inspection)

func set_selection_highlight(marked: bool) -> void:
	modulate = Color(1, 0.83, 0.55) if marked else Color.WHITE

func show_reward_highlight() -> void:
	$RewardHighlight.show()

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
