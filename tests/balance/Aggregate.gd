extends RefCounted

const V131 := preload("res://tests/balance/v13_1/Measurements.gd")
const GroupEffects := preload("res://tests/balance/v13/GroupEffects.gd")
const Counts := preload("res://tests/balance/MetricsCount.gd")
const Stats := preload("res://tests/balance/Stats.gd")
const Encounters := preload("res://tests/balance/EncounterStats.gd")
const Choices := preload("res://tests/balance/ChoiceStats.gd")
const CARD_FIELDS := ["initial_copies", "final_copies", "battle_copies", "hand", "prepared", "played", "returned",
	"discarded_unused", "mulligan", "energy", "hp_damage", "enemy_block_damage", "overkill", "phase_prevented",
	"immune_attacks", "block", "corruption", "enemy_block_removed", "conditional", "draw_requested", "draw_planned", "draw_received_min",
	"draw_received_max", "draw_short_supply_min", "draw_short_supply_max", "draw_lost_battle_end", "energy_planned",
	"bonus_energy_received", "energy_lost_battle_end"]
const COMBO_FIELDS := ["uses", "energy", "block", "hp_damage", "hero_damage", "enemy_block_damage",
	"blight", "enemy_block_removed", "draw_planned", "energy_planned", "wiped"]
const OATH_FIELDS := ["turns", "energy_left", "turns_with_energy", "energy_no_play", "energy_with_play", "activations",
	"carried", "with_guarded_step", "absorbed_min", "absorbed_max", "unused_min", "unused_max"]
const RUN_DISTRIBUTIONS := ["cleared_rooms", "rounds", "deck_size", "corruption", "combat_hp_loss"]
const CHECKED_COMBOS := [["vow", "strike"], ["vow", "lunge"], ["defend", "oath_strike"],
	["guarded_step", "restrained_step"], ["dark_resolve", "step_back"], ["vow", "vow", "attack"],
	["vow", "lab_counterstrike"], ["vow", "lab_decisive_charge"], ["lab_break_stance", "lunge"]]

var group: Dictionary
var cards: Dictionary = {}
var combinations: Dictionary = {}
var oath: Dictionary = {}
var corruption: Dictionary = {}
var rooms: Dictionary = {}
var distributions: Dictionary = {}
var boss_pairs: Array = []
var final_pairs: Array = []
var interruptions: Array = []
var encounters := Encounters.new()
var choices := Choices.new()
var effects: GroupEffects
var measurements: V131

func _init(difficulty: String, strategy: String, v13 := false, v131 := false) -> void:
	if v13:
		effects = GroupEffects.new()
	if v131:
		measurements = V131.new()
		measurements.initialize(Registry.get_dungeon("cursed_dungeon"))
	group = {"difficulty": difficulty, "strategy": strategy, "runs": 0, "won": 0, "lost": 0, "interrupted": 0,
		"boss_reached": 0, "boss_finished": 0, "escapes": 0, "rewards": 0, "forecasts": 0, "limited_turns": 0,
		"mulligan_free": 0, "mulligan_paid": 0, "mulligan_hp": 0, "boss_blight_share": [],
		"losses_by_room": {}}
	for key: String in RUN_DISTRIBUTIONS + ["win_hp", "boss_blight", "boss_hp"]:
		distributions[key] = []

func add(trial: Dictionary) -> void:
	var row: Dictionary = trial.run
	Counts.add(group, "runs")
	Counts.add(group, row.status)
	Counts.add(group, "boss_reached", int(row.boss_reached))
	for key in ["escapes", "rewards", "forecasts", "limited_turns", "mulligan_free", "mulligan_paid", "mulligan_hp"]:
		Counts.add(group, key, row[key])
	for key in RUN_DISTRIBUTIONS:
		distributions[key].append(row[key])
	match row.status:
		"won":
			distributions.win_hp.append(row.hp)
		"lost":
			Counts.add(group.losses_by_room, str(row.room))
		"interrupted":
			interruptions.append({"seed": row.seed, "phase": row.phase, "reason": row.reason, "room": row.room})
	if row.status != "interrupted":
		final_pairs.append([row.corruption, int(row.status == "won")])
	if row.boss_reached:
		distributions.boss_blight.append(row.boss_blight)
		distributions.boss_hp.append(row.boss_hp)
		if row.status != "interrupted":
			Counts.add(group, "boss_finished")
			boss_pairs.append([row.boss_blight, int(row.status == "won")])
	aggregate_trial(trial)

func aggregate_trial(trial: Dictionary) -> void:
	for pair in [[cards, trial.cards], [combinations, trial.combinations], [corruption, trial.corruption]]:
		for id: String in pair[1]:
			Counts.sum_into(Counts.bucket(pair[0], id), pair[1][id])
	Counts.sum_into(oath, trial.oath)
	for encounter: Dictionary in trial.fights:
		encounters.add(encounter)
		if encounter.boss:
			group.boss_blight_share.append(float(encounter.blight_before) / float(maxi(1, encounter.deck_before)))
	for snapshot: Dictionary in trial.rooms:
		var row := Counts.bucket(rooms, str(snapshot.room))
		if row.is_empty():
			row.merge({"copies": [], "share": []})
		row.copies.append(snapshot.corruption)
		row.share.append(float(snapshot.corruption) / float(maxi(1, snapshot.cards)))
	choices.add(trial)
	if effects != null:
		effects.add(trial.effects)
	if measurements != null:
		measurements.merge(trial.measurements)

func summarize() -> Dictionary:
	var completed := int(group.won) + int(group.lost)
	group.win_rate = Stats.rate(group.won, completed)
	group.win_ci95 = Stats.wilson(group.won, completed)
	group.boss_reach_rate = Stats.rate(group.boss_reached, group.runs)
	group.boss_win_rate = Stats.rate(group.won, group.boss_finished)
	group.boss_blight_share = Stats.describe(group.boss_blight_share)
	group.interruptions = interruptions
	group.distributions = {}
	for field: String in distributions:
		group.distributions[field] = Stats.describe(distributions[field])
	group.boss_blight_correlation = Stats.correlation(boss_pairs)
	group.final_blight_correlation = Stats.correlation(final_pairs)
	group.cards = card_rows()
	group.combinations = combo_rows()
	group.control_combinations = watched_rows(group.combinations)
	group.enemies = encounters.summarize()
	group.events = choices.event_rows()
	group.rewards = choices.reward_rows()
	group.corruption = corruption_rows()
	group.oath = oath_row()
	if effects != null:
		effects.summarize(group)
	if measurements != null:
		measurements.summarize(group)
	return group

func card_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in Registry.cards_by_id:
		var model := Registry.get_card(id)
		var row := Counts.bucket(cards, id)
		fill(row, CARD_FIELDS)
		row.merge({"id": id, "name": model.name, "type": model.card_type, "cost": int(model.cost)})
		row.play_rate = Stats.rate(row.played, row.hand)
		row.mean_energy = Stats.rate(row.energy, row.played)
		row.mean_hp_damage = Stats.rate(row.hp_damage, row.played)
		row.mean_block = Stats.rate(row.block, row.played)
		row.damage_per_energy = Stats.rate(row.hp_damage, row.energy)
		row.block_per_energy = Stats.rate(row.block, row.energy)
		row.conditional_rate = Stats.rate(row.conditional, row.played)
		rows.append(row)
	return rows

func combo_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in combinations:
		var row: Dictionary = combinations[id]
		row.id = id
		row.finish_rate = Stats.rate(row.wiped, row.uses)
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.uses > b.uses or (a.uses == b.uses and a.id < b.id))
	return rows

func watched_rows(observed: Array[Dictionary]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for pattern: Array in CHECKED_COMBOS:
		var row := {}
		fill(row, COMBO_FIELDS)
		for observed_row in observed:
			var match_index := 0
			for id: String in str(observed_row.id).split(">"):
				if id == pattern[match_index] or (pattern[match_index] == "attack" and Registry.get_card(id).get("card_type") == "attack"):
					match_index += 1
					if match_index == pattern.size():
						for field in COMBO_FIELDS:
							Counts.add(row, field, observed_row[field])
						break
		row.id = ">".join(pattern)
		row.finish_rate = Stats.rate(row.wiped, row.uses)
		rows.append(row)
	return rows

func corruption_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var keys := corruption.keys()
	keys.sort()
	for key: String in keys:
		var row: Dictionary = corruption[key]
		row.merge({"source": key.get_slice("/", 0), "id": key.get_slice("/", 1)})
		rows.append(row)
	for position in range(1, 1 + Registry.get_dungeon("cursed_dungeon").room_templates[0].length()):
		if str(position) in rooms:
			var values: Dictionary = rooms[str(position)]
			rows.append({"source": "room", "id": str(position), "copies": Stats.describe(values.copies),
				"share": Stats.describe(values.share)})
	return rows

func oath_row() -> Dictionary:
	fill(oath, OATH_FIELDS)
	oath.activation_rate = Stats.rate(oath.activations, oath.turns)
	oath.mean_carry = Stats.rate(oath.carried, oath.activations)
	oath.with_guarded_step_rate = Stats.rate(oath.with_guarded_step, oath.activations)
	return oath

func fill(row: Dictionary, fields: Array) -> void:
	for field: String in fields:
		if not row.has(field):
			row[field] = 0
