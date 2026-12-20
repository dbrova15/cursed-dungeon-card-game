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
const Status := DungeonBattle.Statuses
const DEMO_RULES := "cursed_dungeon"
const ATTACK_METRIC_WIDTH_RATIO := 1.6
const CARD_METRIC_VERTICAL_PADDING := 2.0
enum Target { NONE, HERO, ENEMY }

const ATTACK_STATUS_MARKS := {
	Status.BROKEN_STANCE: {"icon": "block", "caption": "effect.attack_broken_stance", "marker": ""},
	Status.INJURY: {"icon": "damage", "caption": "effect.attack_injury", "marker": CONDITIONAL},
	Status.BREACHED_DEFENSE: {
		"icon": "damage", "caption": "effect.attack_breached_defense", "marker": CONDITIONAL,
		"target": Target.HERO,
	},
	Status.LACERATION: {"icon": "health", "caption": "effect.attack_laceration", "marker": CLOCK},
}

@export_range(0, 18, 1) var caption_font_size := 0
@export_range(0, 48, 1) var metric_minimum_height := 0
@export_range(8, 18, 1) var compact_attack_value_font_size := 14
@export_range(-6, 6, 1) var compact_attack_caption_line_spacing := -1
@export_range(0, 4, 1) var card_metric_inset := 1

func show_effects(effects: Dictionary, unplayable: bool = false) -> float:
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
		add_target_metric("block", str(block), Target.ENEMY if intent else Target.HERO,
			"effect.next_exchange" if intent else "", CLOCK if intent else "")
	add_conditional(effects, "empower", "damage", "effect.next_attack", "+", "", Target.HERO)
	add_conditional(effects, "vs_block", "damage", "effect.against_block", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "vs_attack", "damage", "effect.against_attack", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "reserve", "energy", "effect.no_attacks", "+", CLOCK + CONDITIONAL, Target.HERO)
	add_conditional(effects, "with_oath_block", "damage", "effect.oath_block", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "next_draw", "draw", "effect.next_turn", "+", CLOCK, Target.HERO)
	add_conditional(effects, "draw_without_attacks", "draw", "effect.no_attacks", "+", CLOCK + CONDITIONAL, Target.HERO)
	add_conditional(effects, "draw_with_one_attack", "draw", "effect.one_attack", "+", CLOCK + CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption", "corruption", "effect.now", "+", "", Target.HERO)
	add_conditional(effects, "energy_loss_on_hit", "energy", "effect.on_hit", "−", CLOCK + CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption_after_seal", "corruption", "effect.on_survival", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption_on_survival", "corruption", "effect.on_survival", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption_on_hit", "corruption", "effect.on_hit", "+", CONDITIONAL, Target.HERO)
	if effects.get("break_block", false):
		add_target_metric("block", "½", Target.HERO, "effect.breach")
	add_conditional(effects, "carry", "carry", "effect.carry", "", CLOCK + CONDITIONAL, Target.HERO)
	if effects.has("heal"):
		add_target_metric("heal", "+%d" % effects.heal, Target.HERO)
	if not intent:
		show_reward_effects(effects)
		show_attack_effect(effects)
	if unplayable:
		add_metric("corruption", "", "effect.discard_only")
	return fit_card_metrics()

func show_attack_effect(effects: Dictionary) -> void:
	if effects.get("disruption", false):
		var disruption := add_target_metric("damage", "×", Target.ENEMY, "effect.attack_disrupt_preparation", CLOCK)
		disruption.size_flags_stretch_ratio = ATTACK_METRIC_WIDTH_RATIO
		return
	var status: String = effects.get("status", "")
	if not ATTACK_STATUS_MARKS.has(status):
		return
	var mark: Dictionary = ATTACK_STATUS_MARKS[status]
	var tuning: Dictionary = Registry.get_dungeon(DEMO_RULES).get("status_tuning", {})
	var arguments := {}
	if status == Status.LACERATION:
		arguments.ticks = Status.parameter(tuning, status, "duration", Status.DURATION[status])
	var value := BattleEffectText.configured_state_amount(tuning, status)
	var cell := add_target_metric(mark.icon, value, mark.get("target", Target.ENEMY), mark.caption, mark.marker, arguments)
	cell.size_flags_stretch_ratio = ATTACK_METRIC_WIDTH_RATIO

func fit_card_metrics() -> float:
	var height := 0.0
	var line_offset := -floorf(get_theme_constant("separation") * 0.5)
	var multiple := get_child_count() > 1
	var inset := float(card_metric_inset) if multiple else 0.0
	for cell: Control in get_children():
		var value: Label = cell.get_node("Content/Metric/Value")
		if value.text.ends_with("%"):
			value.add_theme_font_size_override("font_size", compact_attack_value_font_size)
		elif multiple and value.text.length() > 2 and value.get_theme_font_size("font_size") > COMPACT_FONT_SIZE:
			value.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
		var caption: Label = cell.get_node("Content/Caption")
		caption.add_theme_constant_override("line_spacing", compact_attack_caption_line_spacing)
		var icon: TextureRect = cell.get_node("Content/Metric/Icon")
		for badge: Label in icon.get_children():
			badge.position.y = 0
		var marker: Label = icon.get_node("Marker")
		marker.offset_left = 0
		marker.offset_right = SYMBOL_SIZE
		var content: VBoxContainer = cell.get_node("Content")
		var minimum := content.get_combined_minimum_size()
		content.offset_left = inset
		content.offset_right = -inset
		cell.custom_minimum_size.x = minimum.x + inset * 2.0
		height = maxf(height, minimum.y)
		var divider: VSeparator = cell.get_node("Divider")
		# Лінія стоїть у проміжку HBoxContainer між двома клітинками.
		var line_width := divider.offset_right - divider.offset_left
		divider.offset_left = line_offset
		divider.offset_right = line_offset + line_width
	return height + CARD_METRIC_VERTICAL_PADDING

func show_reward_effects(effects: Dictionary) -> void:
	var hp_cost := int(effects.get("hp_cost", 0))
	if hp_cost > 0:
		add_target_metric("health", "−%d" % hp_cost, Target.HERO)
	add_conditional(effects, "remove_count", "corruption", "effect.remove_from_deck", "−", "", Target.HERO)
	if effects.get("remove") == "any":
		add_conditional(effects, "remove_max", "draw", "effect.choose_for_removal", "−", "", Target.HERO)
	add_conditional(effects, "first_hit_reduction", "block", "effect.first_hit", "−", "", Target.HERO)

func clear_metrics() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func add_conditional(effects: Dictionary, key: String, symbol: String, caption: String,
		prefix: String = "+", marker := "", target := Target.NONE) -> void:
	var amount := int(effects.get(key, 0))
	if amount <= 0:
		return
	var cell := add_metric(symbol, "%s%d" % [prefix, amount], caption, target == Target.NONE and not prefix.is_empty(), marker)
	if target != Target.NONE:
		mark_target(cell, target)

func add_target_metric(symbol: String, value: String, target: Target, caption := "", marker := "", arguments := {}) -> Control:
	var cell := add_metric(symbol, value, caption, false, marker, arguments)
	mark_target(cell, target)
	return cell

func mark_target(cell: Control, target: Target) -> void:
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var badge: Label = icon.get_node("HeroTarget" if target == Target.HERO else "EnemyTarget")
	var color := badge.get_theme_color("font_color")
	badge.show()
	icon.self_modulate = color
	cell.get_node("Content/Caption").add_theme_color_override("font_color", color)

func add_metric(symbol: String, value: String, caption: String = "", highlighted: bool = false,
		marker := "", arguments := {}) -> Control:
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
		BattleText.message(note, caption, arguments)
		number.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
	cell.get_node("Divider").visible = not vertical and cell.get_index() > 0
	return cell
