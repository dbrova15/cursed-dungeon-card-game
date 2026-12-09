extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const Stats := preload("res://tests/balance/Stats.gd")

var events: Dictionary = {}
var rewards: Dictionary = {}
var offers := 0

func add(trial: Dictionary) -> void:
	var received := {}
	for fact: Dictionary in trial.decisions:
		match fact.kind:
			"event_enter":
				var row := event(fact.id, "*")
				Counts.add(row, "appearances")
				Counts.add(row, "risky", int(fact.risky))
				for choice: String in fact.unavailable:
					var action := event(fact.id, choice)
					Counts.add(action, "unavailable")
					Counts.add(Counts.bucket(action, "reasons"), fact.unavailable[choice])
			"event_fallback":
				Counts.add(event(fact.id, fact.choice), "fallback")
				Counts.add(event(fact.id, "*"), "fallback")
			"event":
				effect(event(fact.id, fact.choice), fact, trial.run.status)
				effect(event(fact.id, "*"), fact, trial.run.status)
			"reward":
				effect(Counts.bucket(rewards, fact.id), fact, trial.run.status)
				received[fact.id] = true
			"offer":
				offers += 1
				for id: String in fact.available:
					Counts.add(Counts.bucket(rewards, id), "available")
				for id: String in fact.offered:
					Counts.add(Counts.bucket(rewards, id), "offered")
	for id: String in received:
		var reward := Counts.bucket(rewards, id)
		Counts.add(reward, "runs_with_reward")
		Counts.add(reward, "runs_" + str(trial.run.status))
	for item: Dictionary in trial.awards.values():
		var reward := Counts.bucket(rewards, item.id)
		Counts.add(reward, "later_card_plays", item.later_plays)
	for fight: Dictionary in trial.fights:
		var uses := int(fight.abilities.get("endurance_mark", 0))
		if uses > 0:
			Counts.add(Counts.bucket(rewards, "endurance_mark"), "passive_uses", uses)

func event(id: String, choice: String) -> Dictionary:
	return Counts.bucket(Counts.bucket(events, id), choice)

func effect(row: Dictionary, fact: Dictionary, outcome: String) -> void:
	Counts.add(row, "taken")
	Counts.add(row, "forced", int(fact.forced))
	Counts.add(row, "voluntary", int(not fact.forced))
	Counts.add(row, "hp_cost", fact.hp_cost)
	Counts.add(row, "healing", fact.heal)
	Counts.add(row, "gained_blight", fact.corruption)
	Counts.add(row, "removed_blight", fact.removed.count("corruption"))
	for id: String in fact.removed:
		Counts.add(Counts.bucket(row, "cards_removed"), id)
	for modifier in ["energy_first", "energy_second", "attack_modifier"]:
		var value := int(fact.modifiers.get(modifier, 0))
		if value != 0:
			Counts.add(Counts.bucket(row, "modifiers"), modifier, value)
	Counts.add(row, "outcome_" + outcome)
	var benefit: bool = fact.heal > 0 or not fact.removed.is_empty() or not fact.card.is_empty() \
		or fact.encounter or fact.offers_reward or fact.modifiers.values().any(func(v: Variant) -> bool:
			return (v is int or v is float) and float(v) > 0.0)
	Counts.add(row, "benefit", int(benefit))

func event_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in Registry.events_by_id:
		var model := Registry.get_event(id)
		var choices: Array = ["*"] + model.choices.keys()
		var appearances := int(event(id, "*").get("appearances", 0))
		for choice: String in choices:
			var row := event(id, choice)
			row.merge({"id": id, "name": model.name, "choice": choice})
			row.appearances = appearances
			row.unavailable_rate = Stats.rate(int(row.get("unavailable", 0)), appearances) if choice != "*" else null
			row.take_rate = Stats.rate(int(row.get("taken", 0)), appearances)
			row.benefit_rate = Stats.rate(int(row.get("benefit", 0)), int(row.get("taken", 0)))
			rows.append(row)
	return rows

func reward_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in Registry.rewards_by_id:
		var row := Counts.bucket(rewards, id)
		var model := Registry.get_reward(id)
		row.merge({"id": id, "name": model.name, "type": model.type, "tier": model.tier, "offer_windows": offers})
		row.available_rate = Stats.rate(int(row.get("available", 0)), offers)
		row.offer_rate = Stats.rate(int(row.get("offered", 0)), offers)
		row.take_rate = Stats.rate(int(row.get("taken", 0)), int(row.get("offered", 0)))
		var taken := int(row.get("taken", 0))
		var benefit: Variant = Stats.rate(int(row.get("benefit", 0)), taken)
		if model.type == "active":
			benefit = Stats.rate(int(row.get("later_card_plays", 0)), taken)
		elif model.type == "passive":
			benefit = Stats.rate(int(row.get("passive_uses", 0)), taken)
		row.benefit_per_award = benefit
		rows.append(row)
	return rows
