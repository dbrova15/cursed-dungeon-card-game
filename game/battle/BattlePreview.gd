class_name BattlePreview
extends RefCounted

static func calculate(battle: DungeonBattle, order: Array = [], include_feedback := false) -> Dictionary:
	var simulation := copy_for_exchange(battle, include_feedback)
	var used: Array[int] = []
	for index: int in order:
		if index in used or index < 0 or index >= battle.deck.hand.size():
			return {}
		var remaining_index := index
		for previous in used:
			remaining_index -= int(previous < index)
		if not simulation.prepare(remaining_index):
			return {}
		used.append(index)
	simulation.end_turn()
	var result := simulation.turn_history.back() as DungeonBattle.TurnResult
	var forecast := {"result": result, "next_turn": {}}
	if simulation.observe_feedback:
		forecast.hero_hp = simulation.player.hp
		forecast.enemy_hp = simulation.hp
	if result.continues:
		var available := simulation.deck.draw_pile.size() + simulation.deck.discard_pile.size()
		forecast.next_turn = {
			"energy": simulation.energy_for_turn(simulation.round_number + 1),
			"draw": mini(simulation.requested_draw(), available),
			"bonus_draw": maxi(0, mini(simulation.requested_draw(), available) - simulation.hand_size),
			"hero_block": simulation.player.block,
			"enemy_block": simulation.block,
		}
	if simulation.statuses != null or simulation.preparation != null:
		forecast.statuses = simulation.status_state()
		forecast.preparation = simulation.prepared_bonus()
		if result.continues and simulation.statuses != null:
			var ticks := {}
			for id: String in DungeonBattle.Statuses.PERIODIC:
				if simulation.statuses.next_count(id) > 0:
					ticks[id] = {"exchange": simulation.round_number + 1, "damage": simulation.statuses.tick_damage(id)}
			forecast.next_turn.ticks = ticks
	return forecast

static func copy_for_exchange(battle: DungeonBattle, include_feedback := false) -> DungeonBattle:
	var hero := PlayerState.new()
	hero.hp = battle.player.hp
	hero.hp_max = battle.player.hp_max
	hero.energy = battle.player.energy
	hero.energy_max = battle.player.energy_max
	var empty_collection: Array[String] = []
	# Порожня колода дає створити копію без перемішування й доступу до RNG забігу.
	var simulation := DungeonBattle.new(hero, empty_collection, battle.enemy, null, {
		"hand_size": battle.hand_size, "bonus_draw_limit": battle.draw_limit,
		"mulligan_limit": battle.mulligan_limit, "mulligan_free": battle.mulligan_free,
		"status_tuning": battle.status_tuning,
	}, battle.carry, {"mulligan_hp_cost": battle.mulligan_hp_cost}, {}, battle.first_hit_reduction)
	hero.block = battle.player.block
	simulation.deck.hand.assign(battle.deck.hand)
	# Прогноз обміну використовує лише кількість карт, доступних для наступного добору.
	simulation.deck.draw_pile.resize(battle.deck.draw_pile.size() + battle.deck.discard_pile.size())
	simulation.prepared.assign(battle.prepared)
	simulation.hp = battle.hp
	simulation.block = battle.block
	simulation.seal = battle.seal
	simulation.seal_broken_this_round = battle.seal_broken_this_round
	simulation.intent_slot = battle.intent_slot
	simulation.intent = battle.intent.duplicate(true)
	simulation.round_number = battle.round_number
	simulation.scheduled_energy.assign(battle.scheduled_energy)
	simulation.attack_modifier = battle.attack_modifier
	simulation.ignore_corruption = battle.ignore_corruption
	simulation.empower = battle.empower
	simulation.reserve = battle.reserve
	simulation.attacked = battle.attacked
	simulation.next_draw = battle.next_draw
	simulation.next_energy = battle.next_energy
	simulation.turn_start = battle.turn_start.duplicate()
	simulation.observe_feedback = include_feedback or battle.observe_feedback
	if battle.statuses != null:
		simulation.statuses = battle.statuses.duplicate_state()
		simulation.statuses.observing = simulation.observe_feedback
	if battle.preparation != null:
		simulation.preparation = battle.preparation.duplicate_state()
		simulation.preparation.observing = simulation.observe_feedback
	return simulation
