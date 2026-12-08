class_name BattlePreview
extends RefCounted

static func calculate(battle: DungeonBattle) -> Dictionary:
	var simulation := copy_for_exchange(battle)
	simulation.end_turn()
	var result := simulation.turn_history.back() as DungeonBattle.TurnResult
	var forecast := {"result": result, "next_turn": {}}
	if result.continues:
		var available := simulation.deck.draw_pile.size() + simulation.deck.discard_pile.size()
		forecast.next_turn = {
			"energy": simulation.energy_for_turn(simulation.round_number + 1),
			"draw": mini(simulation.requested_draw(), available),
			"bonus_draw": maxi(0, mini(simulation.requested_draw(), available) - simulation.hand_size),
			"hero_block": simulation.player.block,
			"enemy_block": simulation.block,
		}
	return forecast

static func copy_for_exchange(battle: DungeonBattle) -> DungeonBattle:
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
	}, battle.carry, {"mulligan_hp_cost": battle.mulligan_hp_cost}, {}, battle.first_hit_reduction)
	hero.block = battle.player.block
	simulation.collection.assign(battle.collection)
	simulation.deck.hand.assign(battle.deck.hand)
	simulation.deck.discard_pile.assign(battle.deck.discard_pile)
	simulation.deck.draw_pile.assign(battle.deck.draw_pile)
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
	return simulation
