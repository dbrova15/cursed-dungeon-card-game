extends BoxContainer

const CELL := preload("res://game/ui/CardEffect.tscn")
const SYMBOLS := preload("res://game/assets/art/catacombs/card_effects.svg")
const SYMBOL_SIZE := 20
const SYMBOL_INDEX := {"damage": 0, "block": 1, "energy": 2, "carry": 3, "corruption": 4, "health": 5, "heal": 6, "draw": 7}
const BONUS_COLOR := Color("#e9cb7e")
const HERO_COLOR := Color("#a6ceff")
const ENEMY_COLOR := Color("#f2a28b")
const COMPACT_FONT_SIZE := 15
const CLOCK := "◷"
const NEXT_TURN := "→"
const CONDITIONAL := "?"
const EMPOWERED_DAMAGE_MARKER := "↑"
const PROTECTED := "▣"
const Status := DungeonBattle.Statuses
const DEMO_RULES := "cursed_dungeon"
const HP_LOSS_CARD_STATUSES := {
	"lab_deep_cut": Status.LACERATION,
	"lab_piercing_strike": Status.BREACHED_DEFENSE,
	"lab_injuring_strike": Status.INJURY,
}
const INLINE_DRAW_CARD_IDS := ["step_back", "dark_resolve", "restrained_step"]
const FORTITUDE_OATH_ID := "oath_fortitude"
const BATTLE_STANCE_ID := "enemy_rotting_guard.intent.d"
const SEPARATE_UNEQUAL_HIT_INTENTS := [
	"enemy_bone_hound_double_bite_v2", "enemy_bone_priest.intent.e", "enemy_rotting_guard.intent.e",
]
const INLINE_BLOCK_INTENT_IDS := [
	"enemy_bone_hound.intent.e", "enemy_bone_priest_bone_ward", "enemy_catacomb_whisper.intent.d",
	"enemy_fallen_acolyte_vow_guard", "enemy_fallen_acolyte.intent.d",
	"enemy_forgotten_slave.intent.d", "enemy_rotting_guard_guarded_strike_slime",
]
const ATTACK_METRIC_WIDTH_RATIO := 1.6
const CARD_METRIC_VERTICAL_PADDING := 2.0
const COMPACT_INTENT_SYMBOL_SIZE := 16
const COMPACT_INTENT_VALUE_SIZE := 14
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

const INTENT_STATUS_ICONS := {
	Status.EXHAUSTION: "energy",
	Status.MUSCLE_DECAY: "damage",
	Status.BONE_WEAKNESS: "block",
	Status.FLESH_ROT: "health",
}

@export_range(0, 18, 1) var caption_font_size := 0
@export_range(0, 48, 1) var metric_minimum_height := 0
@export_range(8, 18, 1) var compact_attack_value_font_size := 14
@export_range(-6, 6, 1) var compact_attack_caption_line_spacing := -1
@export_range(0, 4, 1) var card_metric_inset := 1
@export var intent_symbols: Control

func show_effects(effects: Dictionary, unplayable: bool = false, card_id := "") -> float:
	clear_metrics()
	if intent_symbols != null:
		var status: String = effects.get("status", "")
		var hp_loss_attack: bool = HP_LOSS_CARD_STATUSES.get(card_id) == status
		var inline_block := card_id in INLINE_BLOCK_INTENT_IDS
		var inline_draw := card_id in INLINE_DRAW_CARD_IDS
		var carried_block := int(effects.get("carry", 0)) if card_id == FORTITUDE_OATH_ID else 0
		var inline_carry := carried_block > 0
		var empowered_intent: bool = bool(effects.get("empowered", false)) or effects.get("announced_phase") == "II"
		var single_row := hp_loss_attack or inline_block or inline_draw or inline_carry or empowered_intent
		var metrics := intent_symbol_metrics(effects, inline_block, empowered_intent)
		if not metrics.is_empty() and metrics.back().has("caption_key"):
			single_row = true
		var hits: Array = effects.get("hit_damage", [])
		var breach := bool(effects.get("break_block", false))
		var unequal_pair: bool = hits.size() == 2 and hits[0] != hits[1] and card_id in SEPARATE_UNEQUAL_HIT_INTENTS
		if unequal_pair or (breach and hits.size() == 2):
			single_row = true
			var tags := [EMPOWERED_DAMAGE_MARKER] if empowered_intent else []
			var second_hit := intent_metric("damage", str(hits[1]), "", tags)
			if breach:
				second_hit.secondary = intent_metric("block", "½", "hero")
			metrics = [intent_metric("damage", str(hits[0]), "", tags), second_hit]
		elif effects.has("displayed_blight"):
			single_row = true
			metrics = [intent_metric("damage", EnemyIntent.damage_text(effects))]
			if int(effects.displayed_blight) > 0:
				var tags := ["crack"] if effects.has("corruption_on_hit") else []
				metrics.append(intent_metric("corruption", "+%d" % int(effects.displayed_blight), "hero", tags))
		elif hp_loss_attack:
			metrics = hp_loss_attack_metrics(effects, status)
		elif inline_draw:
			metrics = next_draw_metrics(effects)
		elif inline_carry:
			var carry := intent_metric("block", str(carried_block), "hero", ["arrow"])
			carry.value_key = "effect.carry_limit"
			metrics.append(carry)
		var compact_icons := hp_loss_attack and status == Status.LACERATION
		intent_symbols.present(metrics, single_row or card_id == BATTLE_STANCE_ID, compact_icons)
		if intent_symbols.visible:
			if not (inline_draw or inline_carry) or intent_symbols.markers_beside_values():
				return intent_symbols.required_height(single_row)
			metrics.clear()
			intent_symbols.present(metrics)
	var damage := int(effects.get("damage", 0))
	var hits := int(effects.get("hits", 1))
	var intent := effects.has("hit_damage")
	if intent:
		if hits > 0 or not effects.has("prepare"):
			add_metric("damage", EnemyIntent.damage_text(effects))
	elif damage > 0:
		add_metric("damage", "%d×%d" % [damage, hits] if hits > 1 else str(damage))
	var block := int(effects.get("effective_block", effects.get("block", 0)))
	if block > 0:
		add_target_metric("block", str(block), Target.ENEMY if intent else Target.HERO,
			"effect.next_exchange" if intent else "", NEXT_TURN if intent else "")
	add_conditional(effects, "empower", "damage", "effect.next_attack", "+", "", Target.HERO)
	add_conditional(effects, "vs_block", "damage", "effect.against_block", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "vs_attack", "damage", "effect.against_attack", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "reserve", "energy", "effect.no_attacks", "+", NEXT_TURN + CONDITIONAL, Target.HERO)
	add_conditional(effects, "with_oath_block", "damage", "effect.oath_block", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "next_draw", "draw", "effect.next_turn", "+", NEXT_TURN, Target.HERO)
	add_conditional(effects, "draw_without_attacks", "draw", "effect.no_attacks", "+", NEXT_TURN + CONDITIONAL, Target.HERO)
	add_conditional(effects, "draw_with_one_attack", "draw", "effect.one_attack", "+", NEXT_TURN + CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption", "corruption", "effect.now", "+", "", Target.HERO)
	add_conditional(effects, "energy_loss_on_hit", "energy", "effect.on_hit", "−", NEXT_TURN + CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption_after_seal", "corruption", "effect.on_survival", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption_on_survival", "corruption", "effect.on_survival", "+", CONDITIONAL, Target.HERO)
	add_conditional(effects, "corruption_on_hit", "corruption", "effect.on_hit", "+", CONDITIONAL, Target.HERO)
	if effects.get("break_block", false):
		add_target_metric("block", "½", Target.HERO, "effect.breach")
	add_conditional(effects, "carry", "carry", "effect.carry", "", NEXT_TURN + CONDITIONAL, Target.HERO)
	if effects.has("heal"):
		var healing := int(effects.heal)
		var caption := "effect.full_hp" if healing == 0 and int(effects.get("maximum_heal", 0)) > 0 else ""
		add_target_metric("heal", "+%d" % healing, Target.HERO, caption)
	if not intent:
		show_reward_effects(effects)
		show_attack_effect(effects)
	if unplayable:
		add_metric("corruption", "", "effect.discard_only")
	return fit_card_metrics(intent, effects.has("status"))

func next_draw_metrics(effects: Dictionary) -> Array[Dictionary]:
	var metrics: Array[Dictionary] = []
	var block := int(effects.get("block", 0))
	var corruption := int(effects.get("corruption", 0))
	var draw_count := int(effects.get("next_draw", 0))
	var condition_key := ""
	for effect: String in ["draw_with_one_attack", "draw_without_attacks"]:
		var conditional_draw := int(effects.get(effect, 0))
		if conditional_draw <= 0:
			continue
		if draw_count > 0:
			return metrics
		draw_count = conditional_draw
		condition_key = "effect.one_attack" if effect == "draw_with_one_attack" else "effect.no_attacks"
	if draw_count <= 0:
		return metrics
	if block > 0:
		metrics.append(intent_metric("block", str(block), "hero"))
	var draw := intent_metric("draw", "+%d" % draw_count, "hero", ["arrow"])
	if not condition_key.is_empty():
		draw.condition_key = condition_key
	metrics.append(draw)
	if corruption > 0:
		metrics.append(intent_metric("corruption", "+%d" % corruption, "hero"))
	return metrics

func hp_loss_attack_metrics(effects: Dictionary, status: String) -> Array[Dictionary]:
	var tuning: Dictionary = Registry.get_dungeon(DEMO_RULES).get("status_tuning", {})
	var amount := BattleEffectText.configured_state_amount(tuning, status)
	var target := "hero" if status == Status.BREACHED_DEFENSE else "enemy"
	var icon := "damage"
	var tags := ["crack"]
	if status == Status.LACERATION:
		var ticks := Status.parameter(tuning, status, "duration", Status.DURATION[status])
		icon = "health"
		tags = ["clock", "×%d" % ticks, "crack"]
	return [
		intent_metric("damage", str(int(effects.damage))),
		intent_metric(icon, amount, target, tags),
	]

func intent_symbol_metrics(effects: Dictionary, inline_block: bool, empowered: bool) -> Array[Dictionary]:
	var metrics: Array[Dictionary] = []
	if not effects.has("hit_damage"):
		return metrics
	var preparation: Dictionary = effects.get("prepare", {})
	var status: String = effects.get("status", preparation.get("status", ""))
	if not (inline_block or empowered or preparation.has("damage") or INTENT_STATUS_ICONS.has(status)):
		return metrics

	if int(effects.hits) > 0:
		var damage_tags := [EMPOWERED_DAMAGE_MARKER] if empowered else []
		metrics.append(intent_metric("damage", EnemyIntent.damage_text(effects), "", damage_tags))
	var phase_blight := int(effects.get("corruption_after_seal", 0))
	if phase_blight > 0:
		metrics.append(intent_metric("corruption", "+%d" % phase_blight, "hero", [CONDITIONAL]))
	var block := int(effects.get("effective_block", effects.block))
	if block > 0:
		var block_metric := intent_metric("block", str(block), "enemy", ["arrow"])
		if status == Status.FLESH_ROT:
			block_metric.tags = []
			block_metric.lower_tags = ["arrow"]
		metrics.append(block_metric)
	if preparation.has("damage"):
		metrics.append(intent_metric("damage", "+%d" % int(preparation.damage), "enemy", ["arrow", "1"]))
	elif INTENT_STATUS_ICONS.has(status):
		var tuning: Dictionary = Registry.get_dungeon(DEMO_RULES).get("status_tuning", {})
		var value := BattleEffectText.configured_state_amount(tuning, status)
		var tags := intent_status_tags(status, bool(effects.get("status_on_hp_loss", false)), tuning)
		var status_metric := intent_metric(INTENT_STATUS_ICONS[status], value, "hero", tags)
		if status == Status.FLESH_ROT:
			status_metric.caption_key = "effect.after_attack" if preparation.has("status") else "effect.next_turn"
		metrics.append(status_metric)
	return metrics

func intent_status_tags(status: String, needs_hp_loss: bool, tuning: Dictionary) -> Array:
	var duration := str(Status.parameter(tuning, status, "duration", Status.DURATION[status]))
	var tags := ["arrow"] if status == Status.EXHAUSTION else ["clock", duration]
	if status == Status.FLESH_ROT:
		tags = ["×" + duration]
	if needs_hp_loss:
		tags.append("crack")
	return tags

func intent_metric(icon: String, value: String, target := "", tags: Array = []) -> Dictionary:
	return {"icon": icon, "value": value, "target": target, "tags": tags}

func show_attack_effect(effects: Dictionary) -> void:
	if effects.get("disruption", false):
		var disruption := add_target_metric("", "×", Target.ENEMY, "effect_f.prep_label")
		disruption.get_node("Content/Metric/Value").add_theme_color_override("font_color", ENEMY_COLOR)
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

func fit_card_metrics(intent: bool, has_status: bool) -> float:
	var three_or_more_intent_metrics := intent and get_child_count() > 2
	var compact_intent := intent and (has_status or three_or_more_intent_metrics)
	var height := 0.0
	var line_offset := -floorf(get_theme_constant("separation") * 0.5)
	var multiple := get_child_count() > 1
	var inset := float(card_metric_inset) if multiple and not compact_intent else 0.0
	for cell: Control in get_children():
		var value: Label = cell.get_node("Content/Metric/Value")
		if compact_intent:
			value.add_theme_font_size_override("font_size", COMPACT_INTENT_VALUE_SIZE)
		elif value.text.ends_with("%"):
			value.add_theme_font_size_override("font_size", compact_attack_value_font_size)
		elif multiple and value.text.length() > 2 and value.get_theme_font_size("font_size") > COMPACT_FONT_SIZE:
			value.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
		var caption := caption_label(cell)
		caption.add_theme_constant_override("line_spacing", compact_attack_caption_line_spacing)
		var metric: HBoxContainer = cell.get_node("Content/Metric")
		if three_or_more_intent_metrics:
			metric.add_theme_constant_override("separation", 0)
		var icon: TextureRect = metric.get_node("Icon")
		var symbol_size := COMPACT_INTENT_SYMBOL_SIZE if compact_intent else SYMBOL_SIZE
		icon.custom_minimum_size = Vector2(symbol_size, symbol_size)
		var content: VBoxContainer = cell.get_node("Content")
		place_card_badges(content, icon)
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

func place_card_badges(content: VBoxContainer, icon: TextureRect) -> void:
	var overlay: Label = icon.get_node("Marker")
	if not overlay.visible:
		return
	var atlas := icon.texture as AtlasTexture
	var icon_index := int(atlas.region.position.x / SYMBOL_SIZE)
	if overlay.text == CONDITIONAL and icon_index in [SYMBOL_INDEX.damage, SYMBOL_INDEX.corruption]:
		var corner: Label = icon.get_node("CornerMarker")
		corner.text = overlay.text
		corner.show()
		overlay.hide()
		return
	var strip: MarginContainer = content.get_node("BadgeStrip")
	var badge: Label = strip.get_node("Badges/Marker")
	badge.text = overlay.text
	badge.add_theme_color_override("font_color", overlay.get_theme_color("font_color"))
	badge.show()
	overlay.hide()
	strip.show()

func show_reward_effects(effects: Dictionary) -> void:
	var hp_cost := int(effects.get("hp_cost", 0))
	if hp_cost > 0:
		add_target_metric("health", "−%d" % hp_cost, Target.HERO)
	add_conditional(effects, "remove_count", "corruption", "effect.remove_from_deck", "−", "", Target.HERO)
	if effects.get("remove") == "any":
		add_conditional(effects, "remove_max", "draw", "effect.choose_for_removal", "−", "", Target.HERO)
	var first_hit_reduction := int(effects.get("first_hit_reduction", 0))
	if first_hit_reduction > 0:
		var first_hit := add_target_metric("damage", "−%d" % first_hit_reduction, Target.HERO, "effect.first_hit")
		first_hit.get_node("Content/Metric/Icon").self_modulate = ENEMY_COLOR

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
	var color := HERO_COLOR if target == Target.HERO else ENEMY_COLOR
	icon.self_modulate = color
	caption_label(cell).add_theme_color_override("font_color", color)

func caption_label(cell: Control) -> Label:
	var condition: HBoxContainer = cell.get_node("Content/Condition")
	return condition.get_node("Caption") if condition.visible else cell.get_node("Content/Caption")

func add_metric(symbol: String, value: String, caption: String = "", highlighted: bool = false,
		marker := "", arguments := {}) -> Control:
	var cell := CELL.instantiate() as Control
	if metric_minimum_height > 0:
		cell.custom_minimum_size.y = metric_minimum_height
	add_child(cell)
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	icon.visible = not symbol.is_empty()
	if icon.visible:
		var texture := AtlasTexture.new()
		texture.atlas = SYMBOLS
		texture.region = Rect2(SYMBOL_INDEX[symbol] * SYMBOL_SIZE, 0, SYMBOL_SIZE, SYMBOL_SIZE)
		icon.texture = texture
	var number := cell.get_node("Content/Metric/Value") as Label
	number.text = value
	number.visible = not value.is_empty()
	if symbol == "energy" and caption == "effect.no_attacks" and marker == NEXT_TURN + CONDITIONAL:
		var timing: Label = cell.get_node("Content/Metric/Clock")
		var condition: HBoxContainer = cell.get_node("Content/Condition")
		timing.text = NEXT_TURN
		timing.show()
		condition.get_node("Question").text = CONDITIONAL
		condition.show()
		cell.get_node("Content/Caption").hide()
	else:
		var badge: Label = icon.get_node("Marker")
		badge.text = marker
		badge.visible = icon.visible and not marker.is_empty()
	if highlighted:
		number.add_theme_color_override("font_color", BONUS_COLOR)
	var note := caption_label(cell)
	note.visible = not caption.is_empty()
	if note.visible:
		if caption_font_size > 0:
			note.add_theme_font_size_override("font_size", caption_font_size)
		BattleText.message(note, caption, arguments)
		number.add_theme_font_size_override("font_size", COMPACT_FONT_SIZE)
	cell.get_node("Divider").visible = not vertical and cell.get_index() > 0
	return cell
