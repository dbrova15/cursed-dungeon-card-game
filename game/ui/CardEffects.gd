extends BoxContainer

const CELL := preload("res://game/ui/CardEffect.tscn")
const SYMBOLS := preload("res://game/assets/art/catacombs/card_effects.svg")
const SYMBOL_SIZE := 20
const SYMBOL_INDEX := {"damage": 0, "block": 1, "energy": 2, "carry": 3, "corruption": 4, "health": 5, "heal": 6, "draw": 7}
const BONUS_COLOR := Color("#e9cb7e")
const COMPACT_FONT_SIZE := 15
const CLOCK := "◷"
const CONDITIONAL := "?"
const PROTECTED := "▣"

@export_range(0, 18, 1) var caption_font_size := 0
@export_range(0, 48, 1) var metric_minimum_height := 0

func show_effects(effects: Dictionary, unplayable: bool = false) -> void:
	clear_metrics()
	var damage := int(effects.get("damage", 0))
	var hits := int(effects.get("hits", 1))
	var intent := effects.has("hit_damage")
	if intent:
		add_metric("damage", EnemyIntent.damage_text(effects))
	elif damage > 0:
		add_metric("damage", "%d×%d" % [damage, hits] if hits > 1 else str(damage))
	var block := int(effects.get("effective_block", effects.get("block", 0)))
	if block > 0:
		add_metric("block", str(block), "effect.next_exchange" if intent else "", false, CLOCK if intent else "")
	add_conditional(effects, "empower", "damage", "effect.next_attack")
	add_conditional(effects, "vs_block", "damage", "effect.against_block", "+", CONDITIONAL)
	add_conditional(effects, "vs_attack", "damage", "effect.against_attack", "+", CONDITIONAL)
	add_conditional(effects, "reserve", "energy", "effect.no_attacks", "+", CLOCK + CONDITIONAL)
	add_conditional(effects, "with_oath_block", "damage", "effect.oath_block", "+", CONDITIONAL)
	add_conditional(effects, "next_draw", "draw", "effect.next_turn", "+", CLOCK)
	add_conditional(effects, "draw_without_attacks", "draw", "effect.no_attacks", "+", CLOCK + CONDITIONAL)
	add_conditional(effects, "draw_with_one_attack", "draw", "effect.one_attack", "+", CLOCK + CONDITIONAL)
	add_conditional(effects, "corruption", "corruption", "effect.now")
	add_conditional(effects, "energy_loss_on_hit", "energy", "effect.on_hit", "−", CLOCK + CONDITIONAL)
	add_conditional(effects, "corruption_after_seal", "corruption", "effect.on_survival", "+", CONDITIONAL)
	add_conditional(effects, "corruption_on_survival", "corruption", "effect.on_survival", "+", CONDITIONAL)
	add_conditional(effects, "corruption_on_hit", "corruption", "effect.on_hit", "+", CONDITIONAL)
	if effects.get("break_block", false):
		add_metric("block", "½", "effect.breach")
	add_conditional(effects, "carry", "carry", "effect.carry", "", CLOCK + CONDITIONAL)
	if effects.has("heal"):
		add_metric("heal", "+%d" % effects.heal)
	if effects.has("hp"):
		add_metric("health", str(int(effects.hp)))
	if unplayable:
		add_metric("corruption", "", "effect.discard_only")

func clear_metrics() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func add_conditional(effects: Dictionary, key: String, symbol: String, caption: String, prefix: String = "+", marker := "") -> void:
	var amount := int(effects.get(key, 0))
	if amount > 0:
		add_metric(symbol, "%s%d" % [prefix, amount], caption, not prefix.is_empty(), marker)

func add_metric(symbol: String, value: String, caption: String = "", highlighted: bool = false, marker := "") -> Control:
	var cell := CELL.instantiate() as Control
	if metric_minimum_height > 0:
		cell.custom_minimum_size.y = metric_minimum_height
	add_child(cell)
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var texture := AtlasTexture.new()
	texture.atlas = SYMBOLS
	texture.region = Rect2(SYMBOL_INDEX[symbol] * SYMBOL_SIZE, 0, SYMBOL_SIZE, SYMBOL_SIZE)
	icon.texture = texture
	var number := cell.get_node("Content/Metric/Value") as Label
	number.text = value
	number.visible = not value.is_empty()
	var badge := icon.get_node("Marker") as Label
	badge.text = marker
	badge.visible = not marker.is_empty()
	if highlighted:
		number.add_theme_color_override("font_color", BONUS_COLOR)
	var note := cell.get_node("Content/Caption") as Label
	note.visible = not caption.is_empty()
	if note.visible:
		if caption_font_size > 0:
			note.add_theme_font_size_override("font_size", caption_font_size)
		BattleText.message(note, caption)
		number.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
	cell.get_node("Divider").visible = not vertical and cell.get_index() > 0
	return cell
