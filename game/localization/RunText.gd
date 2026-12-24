class_name RunText
extends RefCounted

static func reason(cause: Dictionary) -> String:
	return "" if cause.is_empty() else Localization.text("choice." + str(cause.kind), cause.get("arguments", {}))

static func choice(effects: Dictionary, hero: PlayerState, profile: Dictionary, difficulty: String, cards: Array[String]) -> String:
	return effect_summary(RunChoices.effect_values(effects, hero, profile, difficulty, cards))

static func effect_summary(values: Dictionary) -> String:
	var lines: PackedStringArray = []
	if values.hp_cost > 0:
		lines.append(Localization.text("choice.hp_cost", {"hp": values.hp_cost}))
	if values.has("heal"):
		lines.append(Localization.text("choice.heal", {"heal": values.heal, "maximum": values.maximum_heal}))
	if values.corruption > 0:
		lines.append(Localization.text("hud.blight_gain", {"count": values.corruption}))
	if values.has("remove_count"):
		if values.remove_count > 0:
			lines.append(Localization.quantity("choice.remove_corruption", values.remove_count))
	elif values.has("remove"):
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
		lines.append(Localization.text("choice.first_hit", {"damage": int(values.first_hit_reduction)}))
	return "\n".join(lines) if not lines.is_empty() else Localization.text("choice.none")

static func notices(records: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	for record in records:
		if record.kind == "no_rewards":
			lines.append(Localization.text("notice.no_rewards"))
		elif record.kind == "cleansing":
			var detail := Localization.quantity("notice.cleansing", record.count, {
				"source": ContentText.title(record.source, record.id),
			})
			if record.hp_cost > 0:
				detail += " · " + Localization.text("choice.hp_cost", {"hp": record.hp_cost})
			lines.append(detail)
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
	if intent_data.get("empowered", false):
		details += "\n" + Localization.text("intent.acolyte", {"base": intent_data.base_damage, "damage": intent_data.damage})
	if intent_data.has("announced_phase"):
		details += "\n" + Localization.text("intent.locked_phase", {"phase": intent_data.announced_phase})
	return details

static func attack_preview(attack: Dictionary) -> String:
	var detail := Localization.text("forecast.attack", attack)
	if int(attack.get("nominal", attack.damage)) != int(attack.damage):
		detail += "\n" + Localization.text("effect_f.modified_attack", {"nominal": attack.nominal, "damage": attack.damage})
	if attack.immune:
		detail += "\n" + Localization.text("status.immunity")
	for line in attack_effects(attack):
		detail += "\n" + line
	return detail

static func attack_effects(attack: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	for key in ["vs_block", "oath_block", "vs_attack", "empower", "modifier"]:
		if int(attack.get(key, 0)) != 0:
			lines.append(Localization.text("journal.damage_" + key, {
				"card": ContentText.title("card", attack.id), "amount": "%+d" % attack[key],
			}))
	return lines

static func status_details(metrics: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	for metric in metrics:
		lines.append(status_detail(metric))
	return "\n".join(lines)

static func status_detail(metric: Dictionary) -> String:
	if metric.has("localized_detail"):
		return metric.localized_detail.call()
	var arguments: Dictionary = metric.arguments.duplicate()
	arguments["value"] = metric.value
	if arguments.has("enemy_id"):
		arguments["action"] = ContentText.intent(arguments.enemy_id, arguments.slot)
	if arguments.has("card_ids"):
		var cards: PackedStringArray = []
		for id in arguments.card_ids:
			cards.append(ContentText.title("card", id))
		arguments["cards"] = ", ".join(cards)
	var line := Localization.text(metric.detail, arguments)
	if metric.has("event_sources"):
		var turn: int = metric.event_turn
		for source: Dictionary in metric.event_sources:
			var amount := event_energy(source, turn)
			if amount != 0:
				line += "\n" + event_energy_source(source, turn, amount, metric.event_active, metric.mention_future)
	for detail: Dictionary in metric.get("details", []):
		line += "\n" + status_detail(detail)
	return line

static func event_energy(source: Dictionary, turn: int) -> int:
	match turn:
		1: return int(source.get("energy_first", 0))
		2: return int(source.get("energy_second", 0))
	return 0

static func event_energy_source(source: Dictionary, turn: int, amount: int, active: bool, mention_future := true) -> String:
	var key := "status.event_active" if active else "status.event_pending"
	if active and not mention_future:
		key = "status.event_active_current"
	elif event_energy(source, turn + 1) != 0:
		key += "_two"
	return Localization.text(key, {"event": ContentText.title("event", source.id), "amount": "%+d" % amount})

static func turn_start_effects(start: Dictionary, turn: int, sources: Array[Dictionary], mention_future := true) -> PackedStringArray:
	var lines: PackedStringArray = []
	if start.get("immunity_ended", false):
		lines.append(Localization.text("journal.immunity_ended"))
	if start.get("acolyte_empowered", false):
		lines.append(Localization.text("journal.acolyte"))
	for source in sources:
		var scheduled := event_energy(source, turn)
		if scheduled != 0:
			lines.append(event_energy_source(source, turn, scheduled, true, mention_future))
		if turn == 1 and int(source.get("attack_modifier", 0)) != 0:
			lines.append(Localization.text("status.attack_modifier", {"amount": "%+d" % source.attack_modifier}))
	if int(start.get("energy_delta", 0)) != 0 or int(start.get("scheduled_energy", 0)) != 0:
		lines.append(Localization.text("journal.energy_received", {"count": start.energy}))
	if int(start.get("bonus_drawn", 0)) > 0:
		lines.append(Localization.text("journal.extra_drawn", {"count": start.bonus_drawn, "drawn": start.drawn}))
	return lines

static func journal_turn_summary(result: DungeonBattle.TurnResult) -> String:
	return Localization.text("journal.turn", {
		"turn": result.number,
		"enemy": "−%d" % result.enemy_hp_lost if result.enemy_hp_lost > 0 else "0",
		"hero": "−%d" % result.hero_hp_lost if result.hero_hp_lost > 0 else "0",
	})

static func journal_turn_details(result: DungeonBattle.TurnResult, battle: DungeonBattle) -> String:
	var lines := turn_start_effects(result.start_effects, result.number, battle.modifier_sources, result.continues)
	for attack in result.attacks:
		var card := ContentText.title("card", attack.id)
		if attack.immune:
			lines.append(Localization.text("journal.attack_immune", {"card": card}))
		else:
			lines.append(Localization.text("journal.attack_result", {
				"card": card, "damage": attack.damage, "block": attack.blocked, "hp": attack.hp_lost,
			}))
	lines.append(Localization.text("journal.enemy_action", {
		"enemy": ContentText.title("enemy", battle.enemy.id),
		"action": ContentText.intent(battle.enemy.id, result.intent_slot),
	}))
	if not result.response.get("hit_damage", []).is_empty():
		lines.append(Localization.text("journal.enemy_result", {
			"damage": EnemyIntent.damage_text(result.response),
			"hp": result.hero_hp_lost - result.periodic_hero_hp,
		}))
	if result.hero_block_used > 0:
		lines.append(Localization.text("journal.hero_blocked", {"count": result.hero_block_used}))
	if result.enemy_block_used > 0:
		lines.append(Localization.text("journal.enemy_blocked", {"count": result.enemy_block_used}))
	lines.append_array(exchange_effects(result, battle))
	if result.seal_broken:
		lines.append(Localization.text("journal.priest_transition"))
	if result.block_breach:
		lines.append(Localization.text("journal.breach", {"block": result.hero_block_broken}))
	if result.corruption_gained > 0:
		lines.append(Localization.text("hud.blight_gain", {"count": result.corruption_gained}))
	return "\n".join(lines)

static func exchange_effects(result: DungeonBattle.TurnResult, battle: DungeonBattle) -> PackedStringArray:
	var lines: PackedStringArray = []
	for attack in result.attacks:
		if not attack.immune:
			lines.append_array(attack_effects(attack))
	lines.append_array(BattleEffectText.exchange(result, battle))
	if int(result.start_effects.get("first_hit_reduction", 0)) > 0:
		lines.append(Localization.text("journal.endurance_spent", {"count": result.start_effects.first_hit_reduction}))
	if result.corruption_ignored:
		lines.append(Localization.text("journal.whisper_ignored"))
	if result.enemy_block_gained > 0:
		var block_key := "journal.enemy_block_gained" if result.continues else "journal.enemy_block_last"
		lines.append(Localization.text(block_key, {
			"enemy": ContentText.title("enemy", battle.enemy.id), "count": result.enemy_block_gained,
		}))
	if result.unused_empower > 0:
		lines.append(Localization.text("journal.empower_expired", {"count": result.unused_empower}))
	if result.continues:
		lines.append_array(delayed_effects(result))
	elif battle.attack_modifier != 0:
		lines.append(Localization.text("journal.modifier_expired"))
	for source in battle.modifier_sources:
		if event_energy(source, result.number) != 0 and (not result.continues or event_energy(source, result.number + 1) == 0):
			lines.append(Localization.text("journal.event_expired", {"event": ContentText.title("event", source.id)}))
	return lines

static func delayed_effects(result: DungeonBattle.TurnResult) -> PackedStringArray:
	var lines: PackedStringArray = []
	if result.hero_block_carried > 0:
		lines.append(Localization.text("journal.block_carried", {"count": result.hero_block_carried}))
	if result.step_energy > 0:
		lines.append(Localization.text("status.step", {"count": result.step_energy}))
	if result.pounce_loss > 0:
		lines.append(Localization.text("status.pounce", {"count": result.pounce_loss}))
	if result.step_energy > 0 and result.pounce_loss > 0:
		lines.append(Localization.text("journal.energy_combined", {"amount": "%+d" % (result.step_energy - result.pounce_loss)}))
	for report in result.card_effects:
		if int(report.draw) > 0:
			lines.append(Localization.text("journal.draw_queued", {"card": ContentText.title("card", report.id), "count": report.draw}))
	return lines

static func lethal_passive_status(ready: bool) -> String:
	var ability := Localization.text("passive.will_of_the_rotten_god.name")
	return Localization.text("hud.passive_ready" if ready else "hud.passive_spent", {"name": ability})

static func lethal_passive_detail(ready: bool, enemy: Dictionary) -> String:
	var detail := Localization.text("passive.will_of_the_rotten_god.description", {"hp": int(enemy.get("hp_after_seal", 1))})
	var energy := int(enemy.get("hero_energy_after_seal", 0))
	if energy > 0:
		detail += "\n" + Localization.text("passive.will_of_the_rotten_god.hero_energy", {"energy": energy})
	return lethal_passive_status(ready) + "\n" + detail
