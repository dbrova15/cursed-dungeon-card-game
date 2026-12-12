extends RefCounted

const Metrics := preload("res://game/ui/BattleStatusData.gd")
const Effects := preload("res://game/ui/CardEffects.gd")
const Status := DungeonBattle.Statuses
const STATUS_ICONS := {
	Status.MUSCLE_DECAY: "damage", Status.BONE_WEAKNESS: "block",
	Status.EXHAUSTION: "energy", Status.FLESH_ROT: "health",
}

static func rows(battle: DungeonBattle, forecast: Dictionary) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	if battle == null:
		return effects
	var result := forecast.get("result") as DungeonBattle.TurnResult
	if result != null and result.hero_block_carried > 0:
		var block := Metrics.metric("block", result.hero_block_carried, "forecast.hero_block", {}, "", "planning.carry")
		block.details = [Metrics.metric("carry", battle.carry, "status.oath", {"count": battle.carry})]
		effects.append(block)
	var ritual := ritual_warning(battle, forecast, result)
	if not ritual.is_empty():
		effects.append(ritual)
	effects.append_array(battle_conditions(battle, result))
	if result != null and result.continues:
		var turn := battle.round_number + 1
		if battle.event_energy(turn) != 0:
			var energy := Metrics.event_energy_metric(battle, turn, false)
			energy.caption = "planning.event_energy"
			effects.append(energy)
	return effects

static func ritual_warning(battle: DungeonBattle, forecast: Dictionary, result: DungeonBattle.TurnResult) -> Dictionary:
	var held := battle.prepared_bonus()
	var spec: Dictionary = forecast.get("preparation", {}) if result != null else held
	var timing := "effect_f.preparation_held"
	if result != null:
		var applied := result.preparation_events.any(func(event: Dictionary) -> bool:
			return event.kind == "used" and event.applied)
		if applied:
			spec = held
			timing = "planning.preparation_used"
		elif held.is_empty() or result.preparation_events.any(func(event: Dictionary) -> bool:
			return event.kind == "disrupted"):
			timing = "planning.preparation_forecast"
	if not spec.has("status"):
		return {}
	var metric := Metrics.metric("health", "", timing, {}, Effects.CLOCK, "planning.enemy_ritual")
	metric.localized_detail = ritual_detail.bind(timing, spec)
	return metric

static func ritual_detail(timing: String, spec: Dictionary) -> String:
	return Localization.text(timing, {"effect": BattleEffectText.preparation(spec)})

static func battle_conditions(battle: DungeonBattle, result: DungeonBattle.TurnResult) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	var states := battle.status_state()
	for id: String in Status.HERO:
		var active := int(states.active.get(id, 0))
		var pending := int(states.pending.get(id, 0))
		if active == 0 and pending == 0:
			continue
		var entry := Metrics.metric(STATUS_ICONS[id], BattleEffectText.state_amount(battle, id),
			"effect_f." + id, {}, "" if active > 0 else "◷", "planning.short." + id)
		var details: Array[Callable] = []
		if active > 0:
			details.append(BattleEffectText.state_line.bind(battle, id, "active", active))
		if pending > 0:
			details.append(BattleEffectText.state_line.bind(battle, id, "pending", pending))
		entry.localized_detail = Metrics.detail_lines.bind(details)
		effects.append(entry)
	if battle.first_hit_reduction > 0:
		effects.append(Metrics.metric("block", "−%d" % battle.first_hit_reduction, "status.endurance",
			{"count": battle.first_hit_reduction}, "", "planning.endurance"))
	# Після розрахунку ударів модифікатор пояснюється в деталях ряду.
	if battle.attack_modifier != 0 and (result == null or result.attacks.is_empty()):
		var amount := Metrics.signed_value(battle.attack_modifier)
		effects.append(Metrics.metric("damage", amount, "status.attack_modifier", {"amount": amount}, "", "planning.damage"))
	return effects
