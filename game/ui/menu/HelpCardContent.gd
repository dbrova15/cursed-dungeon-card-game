extends RefCounted

const BattleCard := preload("res://game/ui/BattleCard.gd")
const Statuses := preload("res://game/battle/BattleStatuses.gd")
const DEMO_RULES := "cursed_dungeon"
const ENEMY_TIPS := {
	"enemy_bone_hound": "help.catalog.enemy_bone_hound",
	"enemy_bone_priest": "help.catalog.enemy_bone_priest",
	"enemy_catacomb_whisper": "help.catalog.enemy_catacomb_whisper",
	"enemy_fallen_acolyte": "help.catalog.enemy_fallen_acolyte",
	"enemy_forgotten_slave": "help.catalog.enemy_forgotten_slave",
	"enemy_rotting_guard": "help.catalog.enemy_rotting_guard",
}

static func card(id: String) -> Dictionary:
	var model := Registry.get_card(id)
	var effect := card_effect(id, model)
	return entry(ContentText.title("card", id), Localization.text("help.catalog.card." + id),
		effect, BattleCard.card_art(id))

static func card_summary(model: Dictionary) -> String:
	if model.card_type == "corruption":
		return ""
	var effects: Dictionary = model.effects
	var parts := PackedStringArray([Localization.text("help.catalog.energy", {"value": int(model.cost)})])
	if effects.has("damage"):
		parts.append(Localization.text("help.catalog.damage", {"value": int(effects.damage)}))
	if effects.has("block"):
		parts.append(Localization.text("help.catalog.block", {"value": int(effects.block)}))
	return " · ".join(parts)

static func card_effect(id: String, model: Dictionary) -> String:
	return ContentText.field("card", id, "tooltip" if model.has("tooltip") else "description")

static func oath(id: String) -> Dictionary:
	var model := Registry.get_oath(id)
	return entry(ContentText.title("oath", id), Localization.text("help.catalog.oath." + id),
		Localization.text("help.catalog.oath_effect", {"carry": int(model.carry)}), CatacombArt.texture(id))

static func enemy(id: String, portrait: Texture2D) -> Dictionary:
	var model := Registry.get_enemy(id)
	var effect := Localization.text("help.catalog.enemy_hp", {"hp": int(model.hp)})
	if ENEMY_TIPS.has(id):
		effect += "\n" + Localization.text(ENEMY_TIPS[id], {
			"phase_hp": int(model.get("hp_after_seal", 0)),
			"energy": int(model.get("hero_energy_after_seal", 0)),
			"escape_extra": int(model.get("escape_extra", 0)),
		})
	return entry(ContentText.title("enemy", id), ContentText.field("enemy", id, "intro"),
		effect, portrait if portrait != null else CatacombArt.texture(id))

static func intent(enemy_id: String, slot: int) -> Dictionary:
	var action: Dictionary = Registry.get_enemy(enemy_id).actions[slot]
	var action_id: String = "%s.intent.%s" % [enemy_id, ContentText.INTENT_SLOTS[slot]]
	var title := ContentText.intent(enemy_id, slot)
	var art_id: String = action.get("art_id", action_id)
	return entry(title, Localization.text("help.catalog.intent." + action_id),
		intent_effect(action, slot), CatacombArt.texture(art_id))

static func intent_effect(action: Dictionary, slot: int) -> String:
	var base := EnemyIntent.snapshot(action, 0, false, true)
	var text: String
	if action.has("damage_after_seal"):
		var phase_two := EnemyIntent.snapshot(action, 0, false, false)
		var phases := PackedStringArray([phase_effect(base), phase_effect(phase_two),
			Localization.text("help.catalog.phase_lock")])
		text = Localization.text("hud.intent_detail", {"face": slot + 1, "detail": "\n".join(phases)})
	else:
		text = BattleEffectText.intent_detail(slot + 1, base, base, false, false, {})
	if action.has("damage_after_no_attack"):
		var boosted := EnemyIntent.snapshot(action, 0, true, true)
		text += "\n" + Localization.text("intent.acolyte", {"base": int(base.damage), "damage": int(boosted.damage)})
	var status: String = action.get("status", action.get("prepare", {}).get("status", ""))
	if not status.is_empty():
		text += "\n" + status_effect(status)
	return text

static func phase_effect(intent_data: Dictionary) -> String:
	var details := intent_data.duplicate()
	details.erase("announced_phase")
	var effect := BattleEffectText.intent_description(details, details, false, false, {})
	return Localization.text("help.catalog.phase", {
		"phase": intent_data.announced_phase,
		"effect": effect.replace("\n", " · "),
	})

static func status_effect(id: String) -> String:
	var tuning: Dictionary = Registry.get_dungeon(DEMO_RULES).get("status_tuning", {})
	var duration := Statuses.parameter(tuning, id, "duration", Statuses.DURATION[id])
	match id:
		Statuses.EXHAUSTION:
			return Localization.text("help.catalog.exhaustion")
		Statuses.BONE_WEAKNESS:
			var percent := 100 - Statuses.parameter(tuning, id, "block_percent", Statuses.BLOCK_PERCENT)
			return Localization.text("help.catalog.bone_weakness", {"percent": percent, "duration": duration})
		Statuses.MUSCLE_DECAY:
			return Localization.text("help.catalog.muscle_decay", {"percent": 100 - Statuses.OUTGOING_PERCENT, "duration": duration})
		Statuses.FLESH_ROT:
			return Localization.text("help.catalog.rot", {
				"damage": Statuses.parameter(tuning, id, "tick_damage", Statuses.PERIODIC_DAMAGE),
				"ticks": duration,
			})
	return ""

static func event(id: String, profile: Dictionary) -> Dictionary:
	var model := Registry.get_event(id)
	var lines: PackedStringArray = []
	for choice_id: String in model.choices:
		if choice_id == model.safe and model.get("safe_only_easy", false):
			continue
		lines.append(Localization.text("help.catalog.event_choice", {
			"choice": ContentText.choice(id, choice_id),
			"effect": choice_effect(model.choices[choice_id].effects, profile).replace("\n", " · "),
		}))
	lines.append(Localization.text("help.catalog.event_forced", {"choice": ContentText.choice(id, model.forced)}))
	if model.has("fallback"):
		lines.append(Localization.text("help.catalog.event_fallback", {"choice": ContentText.choice(id, model.fallback)}))
	return entry(ContentText.title("event", id), ContentText.field("event", id, "description"),
		"\n".join(lines), CatacombArt.texture(model.get("art_id", id)))

static func reward(id: String, profile: Dictionary) -> Dictionary:
	var model := Registry.get_reward(id)
	var title := ContentText.title("reward", id)
	if model.type == "active":
		var card_id: String = model.effects.card
		var linked := card(card_id)
		return entry(title, linked.description, Localization.text("help.catalog.reward_card", {
			"card": linked.title, "effect": card_summary(Registry.get_card(card_id)) + "\n" + linked.effect,
		}), linked.image)
	return entry(title, Localization.text("help.catalog.reward." + id),
		choice_effect(model.effects, profile), CatacombArt.texture(id))

static func choice_effect(effects: Dictionary, profile: Dictionary) -> String:
	var values := effects.duplicate()
	values.hp_cost = RunChoices.cost(effects, profile)
	values.corruption = RunChoices.corruption(effects, "hardcore")
	if values.has("energy_first"):
		values.energy_first = int(values.energy_first)
	var max_heal := int(values.get("heal", 0))
	values.erase("heal")
	var lines: PackedStringArray = []
	if max_heal > 0:
		lines.append(Localization.text("help.catalog.heal", {"hp": max_heal}))
	if values.get("remove") == "corruption":
		values.erase("remove")
		lines.append(Localization.text("help.catalog.remove_corruption", {"count": int(values.remove_max)}))
	var summary := RunText.effect_summary(values)
	if lines.is_empty() or summary != Localization.text("choice.none"):
		lines.append(summary)
	return "\n".join(lines)

static func entry(title: String, description: String, effect: String, image: Texture2D) -> Dictionary:
	return {"title": title, "description": description, "effect": effect, "image": image}
