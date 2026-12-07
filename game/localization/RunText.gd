class_name RunText
extends RefCounted

static func reason(cause: Dictionary) -> String:
	return "" if cause.is_empty() else Localization.text("choice." + str(cause.kind), cause.get("arguments", {}))

static func choice(effects: Dictionary, hero: PlayerState, profile: Dictionary, difficulty: String) -> String:
	return effect_summary(RunChoices.effect_values(effects, hero, profile, difficulty))

static func effect_summary(values: Dictionary) -> String:
	var lines: PackedStringArray = []
	if values.hp_cost > 0:
		lines.append(Localization.text("choice.hp_cost", {"hp": values.hp_cost}))
	if values.has("heal"):
		lines.append(Localization.text("choice.heal", {"heal": values.heal, "maximum": values.maximum_heal}))
	if values.corruption > 0:
		lines.append(Localization.text("hud.blight_gain", {"count": values.corruption}))
	if values.has("remove"):
		var quantity := "many" if int(values.remove_max) > 1 else "one"
		lines.append(Localization.text("choice.remove_%s_%s" % [quantity, values.remove], {"count": values.remove_max}))
	if values.has("energy_second"):
		lines.append(Localization.text("choice.energy_two_turns", {"energy": values.energy_first}))
	elif values.has("energy_first"):
		lines.append(Localization.text("choice.energy_first_turn", {"energy": values.energy_first}))
	if values.has("attack_modifier"):
		lines.append(Localization.text("choice.attack", {"amount": "%+d" % values.attack_modifier}))
	if values.has("encounter"):
		lines.append(Localization.text("choice.encounter"))
	if values.has("reward"):
		lines.append(Localization.text("choice.reward"))
	if values.has("first_hit_reduction"):
		lines.append(Localization.text("choice.first_hit", {"damage": values.first_hit_reduction}))
	return "\n".join(lines) if not lines.is_empty() else Localization.text("choice.none")

static func notices(records: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	for record in records:
		if record.kind == "no_rewards":
			lines.append(Localization.text("notice.no_rewards"))
		elif record.kind == "event":
			var cause := reason(record.cause)
			var key := "notice.required" if cause.is_empty() else "notice.fallback"
			lines.append(Localization.text(key, {
				"event": ContentText.title("event", record.event_id),
				"choice": ContentText.choice(record.event_id, record.choice_id),
				"reason": cause,
				"detail": effect_summary(record.values).replace("\n", " · "),
			}))
	return " ".join(lines)

static func intent(intent_data: Dictionary) -> String:
	var details := Localization.text("intent.damage", {"damage": EnemyIntent.damage_text(intent_data)})
	if int(intent_data.block) > 0:
		details += " · " + Localization.text("intent.block", {"count": int(intent_data.block)})
	if intent_data.has("first_hit_reduction"):
		details += "\n" + Localization.text("intent.first_hit", {"damage": int(intent_data.first_hit_reduction)})
	if intent_data.get("break_block", false):
		details += "\n" + Localization.text("intent.breach")
	if intent_data.has("energy_loss_on_hit"):
		details += "\n" + Localization.text("intent.energy_loss", {"energy": int(intent_data.energy_loss_on_hit)})
	var blight := int(intent_data.get("corruption_on_survival", 0)) + int(intent_data.get("corruption_after_seal", 0))
	if blight > 0:
		details += "\n" + Localization.text("intent.blight_survive", {"count": blight})
	if intent_data.has("corruption_on_hit"):
		details += "\n" + Localization.text("intent.blight_hit", {"count": int(intent_data.corruption_on_hit)})
	return details

static func lethal_passive_status(ready: bool) -> String:
	var ability := Localization.text("passive.will_of_the_rotten_god.name")
	return Localization.text("hud.passive_ready" if ready else "hud.passive_spent", {"name": ability})

static func lethal_passive_detail(ready: bool) -> String:
	return lethal_passive_status(ready) + "\n" + Localization.text("passive.will_of_the_rotten_god.description")
