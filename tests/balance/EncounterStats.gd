extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const Stats := preload("res://tests/balance/Stats.gd")

var enemies: Dictionary = {}

func add(fight: Dictionary) -> void:
	var row := Counts.bucket(enemies, fight.id)
	if row.is_empty():
		initialize(row, fight.boss)
	Counts.add(row, "encounters")
	Counts.add(row, fight.outcome)
	row.duration.append(fight.turns)
	row.hp_before.append(fight.hp_before)
	row.hp_after.append(fight.hp_after)
	row.hp_delta.append(fight.hp_before - fight.hp_after)
	for key in ["hero_damage", "hero_block", "enemy_blight"]:
		Counts.add(row, key, int(fight.get(key, 0)))
	for slot: String in fight.actions:
		Counts.sum_into(row.actions[slot], fight.actions[slot])
	Counts.sum_into(row.abilities, fight.abilities)
	if not fight.boss:
		return
	var second_phase := int(fight.phase_ii_hp) >= 0
	Counts.add(row, "phase_ii_reached", int(second_phase))
	Counts.add(row, "phase_ii_won", int(second_phase and fight.outcome == "won"))
	Counts.add(row, "double_death", int(fight.double_death))
	Counts.add(row, "phase_i_losses", int(fight.outcome == "lost" and fight.phase == "I"))
	Counts.add(row, "phase_ii_losses", int(fight.outcome == "lost" and fight.phase == "II"))
	row.phase_i_turns.append(int(fight.phase_turns.get("I", 0)))
	if second_phase:
		row.transition_hp.append(fight.phase_ii_hp)
		row.phase_ii_turns.append(int(fight.phase_turns.get("II", 0)))

func initialize(row: Dictionary, boss: bool) -> void:
	row.merge({"boss": boss, "encounters": 0, "won": 0, "lost": 0, "escaped": 0, "interrupted": 0,
		"duration": [], "hp_before": [], "hp_after": [], "hp_delta": [],
		"hero_damage": 0, "hero_block": 0, "enemy_blight": 0,
		"actions": {"A": {}, "B": {}, "C": {}}, "abilities": {},
		"phase_ii_reached": 0, "phase_ii_won": 0, "double_death": 0, "phase_i_losses": 0, "phase_ii_losses": 0,
		"transition_hp": [], "phase_i_turns": [], "phase_ii_turns": []})

func summarize() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in Registry.enemies_by_id:
		var row := Counts.bucket(enemies, id)
		if row.is_empty():
			initialize(row, Registry.get_enemy(id).get("boss", false))
		for field in ["duration", "hp_before", "hp_after", "hp_delta", "transition_hp", "phase_i_turns", "phase_ii_turns"]:
			row[field] = Stats.describe(row[field])
		for slot in ["A", "B", "C"]:
			var action: Dictionary = row.actions[slot]
			action.mean_damage = Stats.rate(int(action.get("damage", 0)), int(action.get("uses", 0)))
			action.frequency = Stats.rate(int(action.get("uses", 0)), round_total(row))
		row.id = id
		row.name = Registry.get_enemy(id).name
		row.loss_rate = Stats.rate(row.lost, row.won + row.lost + row.escaped)
		row.phase_ii_win_rate = Stats.rate(row.phase_ii_won, row.phase_ii_reached)
		row.phase_ii_reach_rate = Stats.rate(row.phase_ii_reached, row.encounters) if row.boss else null
		rows.append(row)
	return rows

func round_total(row: Dictionary) -> int:
	return int(row.actions.A.get("uses", 0)) + int(row.actions.B.get("uses", 0)) + int(row.actions.C.get("uses", 0))
