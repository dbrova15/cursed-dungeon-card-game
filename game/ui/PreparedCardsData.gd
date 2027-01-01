extends RefCounted

const Effects := preload("res://game/ui/CardEffects.gd")
const Metrics := preload("res://game/ui/BattleStatusData.gd")

static func rows(battle: DungeonBattle, forecast: Dictionary) -> Array[Dictionary]:
	if forecast.is_empty():
		return []
	var result: DungeonBattle.TurnResult = forecast.result
	var damage := 0
	var block := 0
	var energy := 0
	var corruption := 0
	var drawers: Array[String] = []
	for report: Dictionary in result.card_effects:
		damage += int(report.get("attack", {}).get("damage", 0))
		block += int(report.block)
		energy += int(report.energy)
		corruption += int(report.corruption)
		if report.draw > 0 and report.id not in drawers:
			drawers.append(report.id)
	var metrics: Array[Dictionary] = [
		Metrics.metric("damage", damage, "planning.damage_detail", {}, "", "planning.damage"),
		Metrics.metric("block", block, "planning.block_detail", {}, "", "hud.block"),
		Metrics.metric("energy", energy, "planning.reserved_detail", {}, "", "planning.reserved"),
	]
	var extra: Array[Dictionary] = []
	var preparation := enemy_preparation(battle, forecast, result)
	if not preparation.is_empty():
		extra.append(preparation)
	extra.append_array(received_bonuses(battle))
	extra.append_array(bonuses(result, forecast.next_turn, drawers, corruption))
	extra.append_array(conditions(result))
	if extra.size() <= 3:
		metrics.append_array(extra)
	else:
		metrics.append_array(extra.slice(0, 2))
		var more := Metrics.metric("health", "+%d" % (extra.size() - 2), "planning.more", {}, "", "planning.more")
		more.details = extra.slice(2)
		metrics.append(more)
	var details := metrics[0]
	details.localized_detail = damage_detail.bind(battle, forecast, damage)
	return metrics

static func current_turn_text(battle: DungeonBattle, forecast: Dictionary) -> String:
	var result: DungeonBattle.TurnResult = forecast.result
	var enemy_change := hp_delta(int(forecast.enemy_hp) - battle.hp)
	if result.seal_broken:
		enemy_change = "%d → %d" % [battle.hp, forecast.enemy_hp]
	return Localization.text("planning.current_turn") + "\n" + Localization.text("planning.current_hp", {
		"enemy": enemy_change, "hero": hp_delta(int(forecast.hero_hp) - battle.player.hp),
	})

static func hp_delta(change: int) -> String:
	if change < 0:
		return "−%d" % -change
	return "+%d" % change if change > 0 else "0"

static func next_turn_text(next: Dictionary) -> String:
	return Localization.text("planning.next_turn_values", {
		"energy": next.energy, "draw": next.draw, "block": next.hero_block,
	})

static func damage_detail(battle: DungeonBattle, forecast: Dictionary, damage: int) -> String:
	var lines := PackedStringArray([
		Localization.text("planning.damage_detail", {"value": damage}),
		BattleEffectText.forecast(battle, forecast),
	])
	var next: Dictionary = forecast.next_turn
	if not next.is_empty():
		lines.append(Localization.text("planning.next_turn") + " · " + next_turn_text(next))
	return "\n".join(lines)

static func bonuses(result: DungeonBattle.TurnResult, next: Dictionary, drawers: Array[String], corruption: int) -> Array[Dictionary]:
	var extra: Array[Dictionary] = []
	var draw := int(next.get("bonus_draw", 0))
	if draw > 0:
		extra.append(Metrics.metric("draw", "+%d" % draw, "status.bonus_draw",
			{"count": draw, "card_ids": drawers}, Effects.CLOCK, "planning.draw"))
	if not next.is_empty() and result.step_energy > 0:
		extra.append(Metrics.metric("energy", "+%d" % result.step_energy, "status.step",
			{"count": result.step_energy}, Effects.CLOCK, "planning.energy_next"))
	if result.unused_empower > 0:
		extra.append(Metrics.metric("damage", "+%d" % result.unused_empower, "status.queued_empower",
			{"amount": "+%d" % result.unused_empower}, "", "card.vow.name"))
	if corruption > 0:
		extra.append(Metrics.metric("corruption", "+%d" % corruption, "hud.blight_gain",
			{"count": corruption}, "", "card.corruption.name"))
	return extra

static func enemy_preparation(battle: DungeonBattle, forecast: Dictionary, result: DungeonBattle.TurnResult) -> Dictionary:
	var held := battle.prepared_bonus()
	var upcoming: Dictionary = forecast.get("preparation", {})
	var spent := result.preparation_events.any(func(event: Dictionary) -> bool: return event.kind == "used")
	if upcoming.is_empty() and not spent:
		return {}
	var spec := held if spent else upcoming
	if not spec.has("damage"):
		return {}
	var disrupted := result.preparation_events.any(func(event: Dictionary) -> bool: return event.kind == "disrupted")
	var timing := "planning.preparation_used" if spent else "effect_f.preparation_held"
	if not spent and (held.is_empty() or disrupted):
		timing = "planning.preparation_forecast"
	var marker := "" if spent else Effects.CLOCK
	var metric := Metrics.metric("damage", "+%d" % int(spec.damage), timing, {}, marker, "planning.enemy_preparation")
	metric.localized_detail = preparation_detail.bind(spec, timing)
	return metric

static func preparation_detail(spec: Dictionary, timing: String) -> String:
	return Localization.text(timing, {"effect": BattleEffectText.preparation(spec)})

static func received_bonuses(battle: DungeonBattle) -> Array[Dictionary]:
	var extra: Array[Dictionary] = []
	var draw := int(battle.turn_start.get("bonus_drawn", 0))
	if draw > 0:
		extra.append(Metrics.metric("draw", "+%d" % draw, "planning.draw_received",
			{}, "", "planning.draw_current"))
	if not battle.turn_history.is_empty():
		var last := battle.turn_history.back() as DungeonBattle.TurnResult
		if last.number + 1 == battle.round_number and last.step_energy > 0:
			extra.append(Metrics.metric("energy", "+%d" % last.step_energy, "planning.energy_received",
				{}, "", "planning.energy_current"))
	return extra

static func conditions(result: DungeonBattle.TurnResult) -> Array[Dictionary]:
	var extra: Array[Dictionary] = []
	var applied: Array[String] = []
	for report: Dictionary in result.card_effects:
		if report.get("disrupted", false):
			extra.append(Metrics.metric("damage", "", "effect_f.prep_disrupted", {}, "", "planning.disruption"))
		if report.get("status_applied", false):
			var id: String = Registry.get_card(report.id).effects.status
			if id not in applied:
				applied.append(id)
				var marker := Effects.CLOCK if id in DungeonBattle.Statuses.PERIODIC else ""
				extra.append(Metrics.metric("health", "", "effect_f." + id, {}, marker, "effect_f." + id))
	return extra
