extends Button

const APPROVED_ART := {
	"strike": preload("res://game/assets/art/catacombs/card_faces/strike.webp"),
	"defend": preload("res://game/assets/art/catacombs/card_faces/defend.webp"),
	"vow": preload("res://game/assets/art/catacombs/card_faces/vow.webp"),
}
const CARD_THEME := preload("res://game/ui/Catacombs.tres")
const COUNTERSTRIKE_ID := "lab_counterstrike"
const V13_HERO_CARD_IDS := [
	COUNTERSTRIKE_ID, "lab_decisive_charge", "lab_injuring_strike", "lab_break_stance",
	"lab_deep_cut", "lab_interrupting_strike", "lab_piercing_strike",
]
@export_range(8, 18, 1) var wrapped_title_size := 13
@export_range(0, 18, 1) var effect_caption_font_size := 0
@export_range(0, 20, 1) var attack_total_extension := 0
@export var mulligan_free_style: StyleBox
@export var mulligan_paid_style: StyleBox
var drag_payload: Dictionary = {}
var base_inspection: Callable
var gives_block := false
var prepared_order := 0
@onready var title_right_with_badge: float = $Name.offset_right
@onready var title_font_size: int = $Name.get_theme_font_size("font_size")
@onready var picture_bottom: float = $Picture.offset_bottom
@onready var footer_top: float = $Footer.offset_top
@onready var effects_bottom: float = $Footer/Effects.offset_bottom
@onready var forecast_damage: Label = $Forecast/Metrics/Damage
@onready var forecast_block: HBoxContainer = $Forecast/Metrics/Block

func _ready() -> void:
	if effect_caption_font_size > 0:
		$Footer/Effects.caption_font_size = effect_caption_font_size

func show_card(id: String, title: String, detail: String, cost: int = -1, effects: Dictionary = {}, returnable: bool = false) -> void:
	var picture := $Picture as TextureRect
	picture.texture = card_art(id)
	var model := Registry.get_card(id) if effects.is_empty() else {}
	var unplayable: bool = model.get("card_type") == "corruption"
	var card_effects: Dictionary = model.get("effects", effects)
	gives_block = int(card_effects.get("block", 0)) > 0
	display_effects(id, card_effects, unplayable)
	$Badge.visible = (cost >= 0 and not unplayable) or returnable
	prepared_order = 0
	$PreparedOrder.hide()
	$Badge/Return.visible = returnable
	$Badge/Diamond.visible = not returnable
	$Badge/Cost.visible = not returnable
	$Badge/Cost.text = str(cost)
	set_card_title(title)
	if model.has("tooltip") or V13_HERO_CARD_IDS.has(id):
		detail = ContentText.field("card", id, "tooltip")
	BattleText.clear(self, &"tooltip_text")
	tooltip_text = title if detail.is_empty() else "%s\n%s" % [title, detail]
	if returnable:
		tooltip_text += "\n" + Localization.text("card.return")

func display_effects(id: String, effects: Dictionary, unplayable: bool) -> void:
	var bonus := int(effects.get("vs_attack", 0)) if id == COUNTERSTRIKE_ID else 0
	var show_total := bonus > 0
	if show_total:
		BattleText.message($Footer/AttackTotal/Condition, "effect.damage_against_attack")
		$Footer/AttackTotal/Damage/Value.text = str(int(effects.get("damage", 0)) + bonus)
		effects = effects.duplicate()
		effects.erase("vs_attack")
	var required_height: float = $Footer/Effects.show_effects(effects, unplayable)
	var normal_height: float = $Footer.offset_bottom - footer_top + effects_bottom - $Footer/Effects.offset_top
	var extension := float(attack_total_extension) if show_total else maxf(0.0, required_height - normal_height)
	var rule: ColorRect = $Footer/AttackTotalRule
	$Footer.offset_top = footer_top - extension
	$Picture.offset_bottom = picture_bottom - extension
	$Footer/Effects.offset_bottom = rule.offset_top if show_total else effects_bottom
	rule.visible = show_total
	$Footer/AttackTotal.visible = show_total

static func card_art(id: String) -> Texture2D:
	var approved := APPROVED_ART.get(id) as Texture2D
	return approved if approved != null else CatacombArt.texture(id)

func set_card_title(title: String) -> void:
	var heading := $Name as Label
	heading.offset_right = title_right_with_badge if $Badge.visible else $Badge.offset_right
	BattleText.clear(heading)
	heading.set_meta(BattleText.TITLE_SIZES, Vector2i(title_font_size, wrapped_title_size))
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
	heading.offset_right = $Badge.offset_right
	BattleText.fit_card_title(heading, heading.text)

func show_forecast(report: Dictionary) -> void:
	var attack: Dictionary = report.get("attack", {})
	forecast_damage.visible = not attack.is_empty()
	forecast_block.visible = gives_block and report.has("block")
	$Forecast.visible = forecast_damage.visible or forecast_block.visible
	var inspection := base_inspection
	if prepared_order > 0:
		inspection = BattleText.join.bind(inspection, Localization.text.bind("planning.card_order", {"order": prepared_order}))
	if forecast_damage.visible:
		forecast_damage.text = "→ %d HP" % attack.hp_lost
		inspection = BattleText.join.bind(inspection, RunText.attack_preview.bind(attack))
	if forecast_block.visible:
		$Forecast/Metrics/Block/Value.text = "+%d" % report.block
		inspection = BattleText.join.bind(inspection, Localization.text.bind("forecast.card_block", {"value": report.block}))
	BattleText.bind(self, &"tooltip_text", inspection)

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
