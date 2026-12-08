class_name BattleStatusData
extends RefCounted

const Effects := preload("res://game/ui/CardEffects.gd")

static func hero(battle: DungeonBattle, forecast: Dictionary, active_turn: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [metric("block", battle.player.block, "status.hero_block", {}, "", "hud.block")]
	if battle.first_hit_reduction > 0:
		rows.append(metric("block", "−%d" % battle.first_hit_reduction, "status.endurance",
			{"count": battle.first_hit_reduction}, Effects.PROTECTED, "hud.status_mark"))
	if battle.attack_modifier != 0:
		rows.append(metric("damage", signed_value(battle.attack_modifier), "status.attack_modifier",
			{"amount": signed_value(battle.attack_modifier)}, "", "status.attack_label"))
	var result := forecast.get("result") as DungeonBattle.TurnResult
	var empower := result.unused_empower if result != null else battle.empower if active_turn else 0
	if empower > 0:
		rows.append(metric("damage", signed_value(empower), "status.queued_empower" if result != null else "status.empower",
			{"amount": signed_value(empower)}, Effects.CLOCK, "card.vow.name"))
	if active_turn and battle.event_energy(battle.round_number) != 0:
		rows.append(event_energy_metric(battle, battle.round_number, true))
	return rows

static func event_energy_metric(battle: DungeonBattle, turn: int, active: bool) -> Dictionary:
	var amount := signed_value(battle.event_energy(turn))
	var entry := metric("energy", amount, "status.event_energy", {"amount": amount}, "", "status.event_energy_label")
	entry.event_sources = battle.modifier_sources
	entry.event_turn = turn
	entry.event_active = active
	entry.mention_future = false
	return entry

static func enemy(battle: DungeonBattle, has_intent: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if battle.block > 0:
		rows.append(metric("block", battle.block, "status.enemy_block"))
	if has_intent and int(battle.intent.block) > 0:
		var block := int(battle.intent.block)
		rows.append(metric("block", block, "status.planned_block",
			{"count": block, "enemy_id": battle.enemy.id, "slot": battle.intent_slot}, Effects.CLOCK))
	if has_intent and battle.intent.get("empowered", false):
		var bonus := int(battle.intent.damage) - int(battle.intent.base_damage)
		rows.append(metric("damage", signed_value(bonus), "status.acolyte",
			{"base": battle.intent.base_damage, "damage": battle.intent.damage, "enemy_id": battle.enemy.id, "slot": battle.intent_slot}))
	if battle.ignore_corruption:
		rows.append(metric("corruption", 1, "status.whisper", {}, Effects.CONDITIONAL))
	if battle.enemy.seal:
		rows.append(metric("block", "I" if battle.seal else "II", "status.priest_phase_one" if battle.seal else "status.priest_phase_two"))
		if battle.seal:
			rows.append(metric("block", "", "status.will_ready", {}, Effects.PROTECTED + Effects.CONDITIONAL))
		elif battle.seal_broken_this_round:
			rows.append(metric("block", "", "status.immunity", {}, Effects.PROTECTED))
	return rows

static func next_turn(battle: DungeonBattle, forecast: Dictionary) -> Array[Dictionary]:
	var values: Dictionary = forecast.get("next_turn", {})
	if values.is_empty():
		return []
	var result: DungeonBattle.TurnResult = forecast.result
	var energy := metric("energy", values.energy, "forecast.energy", {}, Effects.CLOCK, "forecast.energy_label")
	var energy_sources: Array[Dictionary] = []
	if result.step_energy > 0:
		energy_sources.append(metric("energy", signed_value(result.step_energy), "status.step", {"count": result.step_energy}))
	if result.pounce_loss > 0:
		energy_sources.append(metric("energy", "−%d" % result.pounce_loss, "status.pounce", {"count": result.pounce_loss}))
	var upcoming_turn := battle.round_number + 1
	if battle.event_energy(upcoming_turn) != 0:
		energy_sources.append(event_energy_metric(battle, upcoming_turn, false))
	energy.details = energy_sources
	var draw := metric("draw", values.draw, "forecast.draw", {}, Effects.CLOCK, "forecast.draw_label")
	if int(values.bonus_draw) > 0:
		var card_ids: Array[String] = []
		for report in result.card_effects:
			if int(report.draw) > 0 and not card_ids.has(report.id):
				card_ids.append(report.id)
		draw.details = [metric("draw", signed_value(values.bonus_draw), "status.bonus_draw", {"count": values.bonus_draw, "card_ids": card_ids})]
	var hero_block := metric("block", values.hero_block, "forecast.hero_block", {}, Effects.CLOCK, "forecast.hero_label")
	if result.hero_block_carried > 0:
		hero_block.details = [metric("carry", battle.carry, "status.oath", {"count": battle.carry})]
	return [energy, draw, hero_block, metric("block", values.enemy_block, "forecast.enemy_block", {}, Effects.CLOCK, "forecast.enemy_label")]

static func metric(icon: String, value: Variant, detail: String, arguments := {}, marker := "", caption := "") -> Dictionary:
	return {"icon": icon, "value": str(value), "detail": detail, "arguments": arguments, "marker": marker, "caption": caption}

static func signed_value(amount: int) -> String:
	return "%+d" % amount if amount >= 0 else "−%d" % absi(amount)
