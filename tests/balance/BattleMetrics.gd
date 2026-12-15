extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const SLOTS := ["A", "B", "C", "D", "E"]

var entry: Dictionary
var carry_pending := 0
var draw_pending: Dictionary = {}
var energy_pending: Dictionary = {}
var cards: Dictionary
var combinations: Dictionary
var oath: Dictionary

func _init(run: DungeonRun, per_card: Dictionary, combos: Dictionary, oath_stats: Dictionary) -> void:
	var battle := run.battle
	entry = {
		"id": battle.enemy.id, "room": run.room + 1, "boss": battle.enemy.get("boss", false),
		"hp_before": run.hero.hp, "hp_after": run.hero.hp, "outcome": "interrupted",
		"blight_before": run.cards.count("corruption"), "deck_before": run.cards.size(),
		"turns": 0, "actions": {}, "abilities": {}, "phase_turns": {}, "phase": "",
		"phase_ii_hp": -1, "double_death": false,
	}
	cards = per_card
	combinations = combos
	oath = oath_stats

func start_turn(battle: DungeonBattle) -> void:
	arrivals(battle.deck.hand)
	Counts.add(Counts.bucket(entry.actions, SLOTS[battle.intent_slot]), "announced")
	var actual := int(battle.turn_start.bonus_drawn)
	Counts.add(entry, "draw_bonus_received", actual)
	var total := total_draw()
	for id: String in draw_pending:
		var planned := int(draw_pending[id])
		var stats := Counts.bucket(cards, id)
		var lower := maxi(0, actual - (total - planned))
		var upper := mini(actual, planned)
		Counts.add(stats, "draw_received_min", lower)
		Counts.add(stats, "draw_received_max", upper)
		Counts.add(stats, "draw_short_supply_min", planned - upper)
		Counts.add(stats, "draw_short_supply_max", planned - lower)
	draw_pending.clear()
	for id: String in energy_pending:
		var gained := mini(int(battle.turn_start.energy), int(energy_pending[id]))
		Counts.add(Counts.bucket(cards, id), "bonus_energy_received", gained)
		Counts.add(entry, "card_energy_received", gained)
	energy_pending.clear()

func arrivals(ids: Array[String]) -> void:
	for id in ids:
		Counts.add(Counts.bucket(cards, id), "hand")

func mulligan(before_hand: Array[String], indices: Array, battle: DungeonBattle, preview: Dictionary) -> void:
	for index: int in indices:
		Counts.add(Counts.bucket(cards, before_hand[index]), "mulligan")
	var drawn: Array[String] = []
	drawn.assign(battle.deck.hand.slice(battle.deck.hand.size() - indices.size()))
	arrivals(drawn)
	Counts.add(entry, "mulligan_free", preview.free)
	Counts.add(entry, "mulligan_paid", indices.size() - int(preview.free))
	Counts.add(entry, "mulligan_hp", preview.cost)
	Counts.add(entry, "mulligan_blight", preview.corruption)
	Counts.add(entry, "mulligan_blight_hp", int(preview.corruption) * battle.mulligan_hp_cost)

func exchange(result: DungeonBattle.TurnResult, unused: Array[String]) -> Dictionary:
	var facts: Dictionary = result.metrics
	entry.turns += 1
	entry.hp_after = facts.hero_hp_after
	entry.phase = facts.phase
	Counts.add(entry.phase_turns, facts.phase)
	Counts.add(entry, "hero_damage", result.hero_hp_lost)
	Counts.add(entry, "hero_block", result.hero_block_used)
	var action := Counts.bucket(entry.actions, SLOTS[result.intent_slot])
	Counts.add(action, "uses")
	Counts.add(action, "damage", result.hero_hp_lost - result.periodic_hero_hp)
	Counts.add(action, "blocked", result.hero_block_used)
	for id in unused:
		Counts.add(Counts.bucket(cards, id), "discarded_unused")
	var played := record_cards(result)
	var blight := result.corruption_gained - int(played.corruption)
	Counts.add(entry, "enemy_blight", blight)
	Counts.sum_into(action, {"raw_damage": facts.raw_incoming, "enemy_block_created": result.enemy_block_gained,
		"conditional": int(facts.conditional_bonus > 0), "conditional_bonus": facts.conditional_bonus, "blight": blight})
	record_enemy_block(result, unused, played)
	record_enemy_abilities(result)
	record_oath(result, played)
	record_combination(result, played)
	if not result.continues:
		entry.outcome = "lost" if int(facts.hero_hp_after) == 0 else "won"
		Counts.add(entry, "enemy_block_unused_at_end", result.enemy_block_gained)
		finish_pending()
	return played

func record_cards(result: DungeonBattle.TurnResult) -> Dictionary:
	var played := {"ids": [], "energy": 0, "block": 0, "corruption": 0, "draw": 0}
	var empower_sources := {}
	for report: Dictionary in result.card_effects:
		var id: String = report.id
		var stats := Counts.bucket(cards, id)
		played.ids.append(id)
		Counts.add(stats, "played")
		Counts.add(stats, "enemy_block_removed", int(report.get("enemy_block_removed", 0)))
		for key in ["energy", "block", "corruption"]:
			Counts.add(stats, key, int(report[key]))
			Counts.add(played, key, int(report[key]))
		var attack: Dictionary = report.get("attack", {})
		if not attack.is_empty():
			Counts.add(stats, "hp_damage", attack.hp_lost)
			Counts.add(stats, "enemy_block_damage", attack.blocked)
			Counts.add(stats, "overkill", attack.overkill)
			Counts.add(stats, "immune_attacks", int(attack.immune))
			Counts.add(stats, "phase_prevented", attack.phase_prevented)
			var conditional := int(attack.vs_block) + int(attack.oath_block) + int(attack.get("vs_attack", 0))
			Counts.add(stats, "conditional", int(not attack.immune and conditional > 0))
			if not attack.immune and attack.empower > 0:
				for source: String in empower_sources:
					Counts.add(Counts.bucket(cards, source), "conditional", empower_sources[source])
			empower_sources.clear()
		if report.empower > 0:
			Counts.add(empower_sources, id)
		if report.draw_requested > 0:
			Counts.add(stats, "draw_requested", report.draw_requested)
			Counts.add(stats, "draw_planned", report.draw)
			Counts.add(played, "draw", report.draw)
			Counts.add(draw_pending, id, report.draw)
			if id == "restrained_step" and report.draw > 0:
				Counts.add(stats, "conditional")
		if report.step_planned > 0:
			Counts.add(energy_pending, id, report.step_planned)
			Counts.add(stats, "energy_planned", report.step_planned)
			Counts.add(stats, "conditional")
	return played

func record_enemy_block(result: DungeonBattle.TurnResult, unused: Array[String], played: Dictionary) -> void:
	Counts.sum_into(entry, {"enemy_block_created": result.enemy_block_gained, "enemy_block_absorbed": result.enemy_block_used,
		"enemy_block_stripped": result.enemy_block_removed, "enemy_block_expired": result.metrics.enemy_block_expired})
	if int(result.metrics.hits) > 0:
		return
	Counts.add(entry, "defense_exchanges")
	var available: Array = unused + played.ids
	var start_energy := int(result.metrics.energy_left) + int(played.energy)
	for id: String in available:
		var model := Registry.get_card(id)
		if model.card_type == "attack" and int(model.cost) <= start_energy:
			Counts.add(entry, "attack_windows")
			Counts.add(entry, "attack_windows_used", int(result.metrics.attacked))
			break

func record_enemy_abilities(result: DungeonBattle.TurnResult) -> void:
	var effects := {
		"block_breach": int(result.block_breach), "corruption_ignored": int(result.corruption_ignored),
		"pounce": int(result.pounce_loss > 0), "acolyte_empowered": int(result.start_effects.acolyte_empowered),
		"seal_broken": int(result.seal_broken), "endurance_mark": int(result.start_effects.first_hit_reduction > 0),
		"priest_immunity": int(result.attacks.any(func(attack: Dictionary) -> bool: return attack.immune)),
	}
	Counts.sum_into(entry.abilities, effects)
	if result.seal_broken:
		entry.phase_ii_hp = result.metrics.hero_hp_after
	entry.double_death = result.metrics.hero_hp_after == 0 and result.metrics.enemy_hp_after == 0

func record_oath(result: DungeonBattle.TurnResult, played: Dictionary) -> void:
	var left := int(result.metrics.energy_left)
	Counts.add(oath, "turns")
	Counts.add(oath, "energy_left", left)
	Counts.add(oath, "turns_with_energy", int(left > 0))
	Counts.add(oath, "energy_no_play", left if not result.metrics.can_prepare_more else 0)
	Counts.add(oath, "energy_with_play", left if result.metrics.can_prepare_more else 0)
	Counts.add(oath, "activations", int(result.hero_block_carried > 0))
	Counts.add(oath, "carried", result.hero_block_carried)
	Counts.add(oath, "with_guarded_step", int(result.hero_block_carried > 0 and "guarded_step" in played.ids))
	var minimum := maxi(0, result.hero_block_used - int(played.block))
	var maximum := mini(carry_pending, result.hero_block_used)
	Counts.add(oath, "absorbed_min", mini(carry_pending, minimum))
	Counts.add(oath, "absorbed_max", maximum)
	Counts.add(oath, "unused_min", carry_pending - maximum)
	Counts.add(oath, "unused_max", carry_pending - mini(carry_pending, minimum))
	carry_pending = result.hero_block_carried

func record_combination(result: DungeonBattle.TurnResult, played: Dictionary) -> void:
	var key := ">".join(played.ids) if not played.ids.is_empty() else "(empty)"
	var combo := Counts.bucket(combinations, key)
	Counts.sum_into(combo, {"uses": 1, "energy": played.energy, "block": played.block,
		"hp_damage": result.enemy_hp_lost, "hero_damage": result.hero_hp_lost,
		"enemy_block_damage": result.enemy_block_used, "enemy_block_removed": result.enemy_block_removed, "blight": played.corruption, "draw_planned": played.draw,
		"energy_planned": result.step_energy, "wiped": int(entry.outcome == "won")})

func close(outcome: String, hp: int) -> void:
	entry.hp_after = hp
	entry.outcome = outcome
	finish_pending()

func finish_pending() -> void:
	for id: String in draw_pending:
		Counts.add(Counts.bucket(cards, id), "draw_lost_battle_end", draw_pending[id])
	for id: String in energy_pending:
		Counts.add(Counts.bucket(cards, id), "energy_lost_battle_end", energy_pending[id])
	Counts.add(oath, "unused_min", carry_pending)
	Counts.add(oath, "unused_max", carry_pending)
	draw_pending.clear()
	energy_pending.clear()
	carry_pending = 0

func total_draw() -> int:
	var total := 0
	for count: int in draw_pending.values():
		total += count
	return total
