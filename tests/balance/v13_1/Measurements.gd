extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const LUNGE := "lunge"
const BREAK := "lab_break_stance"
const INTERRUPT := "lab_interrupting_strike"

const FIELDS := {
	"reward_pool": ["kind", "id", "windows", "full_positions", "full_ids", "available_positions",
		"available_ids", "available_windows", "offered", "offered_windows", "taken", "healing",
		"cleansed", "hp_cost", "empty_windows", "short_windows", "duplicate_offers",
		"filtered_minimum_hp", "filtered_no_corruption", "filtered_last_card",
		"filtered_no_target", "filtered_equipped"],
	"status_encounters": ["enemy", "id", "attempts", "applied", "refreshed", "no_hp_loss", "hero_dead", "immune",
		"active", "ticks", "periodic_hp", "lethal", "phase_transitions", "immune_ticks", "missed",
		"nominal_block", "nominal_damage", "nominal_energy"],
	"card_context": ["id", "plays", "without_block", "with_block", "blocking_intent",
		"no_preparation", "prepared_enemy", "available_interrupt", "disrupted", "block"],
}

var data := {"reward_pool": {}, "status_encounters": {}, "card_context": {}}
var full_rewards := {}
var has_preparation := false
var can_interrupt := false

func initialize(rules: Dictionary) -> void:
	if rules.has("reward_positions"):
		for position: Dictionary in rules.reward_positions:
			Counts.add(full_rewards, position.id)
	else:
		for id: String in rules.rewards:
			full_rewards[id] = 1

func offer(fact: Dictionary) -> void:
	var group := data.reward_pool as Dictionary
	var overall := Counts.bucket(group, "pool/all")
	Counts.add(overall, "windows")
	Counts.add(overall, "empty_windows", int(fact.offered.is_empty()))
	Counts.add(overall, "short_windows", int(fact.offered.size() < 3))
	var duplicate_count := 0
	var offered_ids := {}
	var offered_categories := {}
	for id: String in fact.offered:
		duplicate_count += int(offered_ids.has(id))
		offered_ids[id] = true
		offered_categories[category(id)] = true
		reward_add(id, "offered")
		Counts.add(Counts.bucket(group, "reward/" + id), "offered_windows")
	Counts.add(overall, "duplicate_offers", duplicate_count)
	Counts.add(overall, "offered_windows", int(not offered_ids.is_empty()))
	for kind: String in offered_categories:
		Counts.add(Counts.bucket(group, "category/" + kind), "offered_windows")
	var available_categories := {}
	for id: String in fact.available:
		reward_add(id, "available_ids")
		reward_add(id, "available_positions", int(full_rewards[id]))
		Counts.add(Counts.bucket(group, "reward/" + id), "available_windows")
		available_categories[category(id)] = true
	Counts.add(overall, "available_windows", int(not fact.available.is_empty()))
	for kind: String in available_categories:
		Counts.add(Counts.bucket(group, "category/" + kind), "available_windows")
	for id: String in fact.filtered:
		reward_add(id, "filtered_" + str(fact.filtered[id]), int(full_rewards[id]))

func reward(fact: Dictionary) -> void:
	reward_add(fact.id, "taken")
	reward_add(fact.id, "healing", fact.heal)
	reward_add(fact.id, "cleansed", fact.removed.count("corruption"))
	reward_add(fact.id, "hp_cost", fact.hp_cost)

func reward_add(id: String, field: String, value := 1) -> void:
	var group := data.reward_pool as Dictionary
	Counts.add(Counts.bucket(group, "pool/all"), field, value)
	Counts.add(Counts.bucket(group, "reward/" + id), field, value)
	Counts.add(Counts.bucket(group, "category/" + category(id)), field, value)

static func category(id: String) -> String:
	match id:
		"rest", "bitter_potion": return "healing"
		"purification_scroll", "forbidden_ritual": return "cleansing"
		"purified_vow": return "remove_any"
		"endurance_mark": return "passive"
		"hollow_gaze": return "negative"
	return "combat"

func planning(battle: DungeonBattle) -> void:
	has_preparation = not battle.prepared_bonus().is_empty()
	can_interrupt = has_preparation and INTERRUPT in battle.deck.hand and battle.player.energy >= int(Registry.get_card(INTERRUPT).cost)

func exchange(battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	status_events(battle.enemy.id, result.status_events)
	for report: Dictionary in result.card_effects:
		var id: String = report.id
		if id not in [LUNGE, BREAK, INTERRUPT, "lab_counterstrike"]:
			continue
		var row := Counts.bucket(data.card_context, id)
		Counts.add(row, "plays")
		Counts.add(row, "block", report.block)
		if id == LUNGE:
			Counts.add(row, "with_block" if report.attack.vs_block > 0 else "without_block")
		if id == BREAK:
			Counts.add(row, "blocking_intent", int(battle.intent.block > 0))
		if id == INTERRUPT:
			Counts.add(row, "prepared_enemy" if has_preparation else "no_preparation")
			Counts.add(row, "disrupted", int(report.disrupted))
	if can_interrupt:
		Counts.add(Counts.bucket(data.card_context, INTERRUPT), "available_interrupt")

func status_events(enemy: String, events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		var row := Counts.bucket(data.status_encounters, enemy + "/" + event.id)
		match event.kind:
			"application":
				Counts.add(row, "attempts")
				Counts.add(row, "applied" if event.failure.is_empty() else event.failure)
				Counts.add(row, "refreshed", int(event.refresh))
			"active":
				Counts.add(row, "active")
			"tick":
				Counts.add(row, "ticks")
				Counts.add(row, "periodic_hp", event.hp)
				Counts.add(row, "lethal", int(event.lethal))
				Counts.add(row, "phase_transitions", int(event.phase))
				Counts.add(row, "immune_ticks", int(event.immune))
			"missed":
				Counts.add(row, "missed", event.value)
			"modifier":
				Counts.add(row, "nominal_" + event.field, event.value)

func merge(run: Dictionary) -> void:
	for table: String in FIELDS:
		for key: String in run[table]:
			Counts.sum_into(Counts.bucket(data[table], key), run[table][key])

func summarize(group: Dictionary) -> void:
	var n := int(data.reward_pool.get("pool/all", {}).get("windows", 0))
	for id: String in full_rewards:
		reward_add(id, "full_ids")
		reward_add(id, "full_positions", int(full_rewards[id]))
	for table: String in FIELDS:
		var rows: Array[Dictionary] = []
		for key: String in data[table]:
			var row: Dictionary = data[table][key]
			match table:
				"reward_pool":
					row.kind = key.get_slice("/", 0)
					row.id = key.get_slice("/", 1)
					row.windows = n
				"status_encounters":
					row.enemy = key.get_slice("/", 0)
					row.id = key.get_slice("/", 1)
				"card_context":
					row.id = key
			rows.append(row)
		group[table] = rows
