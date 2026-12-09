extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const Fight := preload("res://tests/balance/BattleMetrics.gd")
const P := DungeonRun.Phase

var cards: Dictionary = {}
var combinations: Dictionary = {}
var oath: Dictionary = {}
var fights: Array[Dictionary] = []
var decisions: Array[Dictionary] = []
var corruption: Dictionary = {}
var rooms: Array[Dictionary] = []
var awards: Dictionary = {}
var fight: Fight
var battle: DungeonBattle
var trace: FileAccess

func _init(run: DungeonRun, output: FileAccess = null) -> void:
	trace = output
	for id in run.cards:
		Counts.add(Counts.bucket(cards, id), "initial_copies")

func begin_battle(run: DungeonRun) -> void:
	if battle == run.battle:
		return
	if fight != null:
		fight.finish_pending()
	battle = run.battle
	fight = Fight.new(run, cards, combinations, oath)
	fights.append(fight.entry)
	for id in run.cards:
		Counts.add(Counts.bucket(cards, id), "battle_copies")
	log_line({"kind": "battle", "enemy": battle.enemy.id, "room": run.room + 1, "hp": run.hero.hp})

func start_turn() -> void:
	fight.start_turn(battle)
	log_line({"kind": "hand", "room": fight.entry.room, "turn": battle.round_number, "hand": battle.deck.hand,
		"intent_slot": battle.intent_slot, "start": battle.turn_start, "hp": battle.player.hp})

func mulligan(before: Array[String], indices: Array, preview: Dictionary) -> void:
	fight.mulligan(before, indices, battle, preview)
	count_blight("mulligan", "corruption", "replaced", preview.corruption)
	count_blight("mulligan", "corruption", "hp", int(preview.corruption) * battle.mulligan_hp_cost)
	log_line({"kind": "mulligan", "room": fight.entry.room, "indices": indices, "cost": preview.cost})

func prepared(id: String) -> void:
	Counts.add(Counts.bucket(cards, id), "prepared")

func returned(id: String) -> void:
	Counts.add(Counts.bucket(cards, id), "returned")

func exchange(result: DungeonBattle.TurnResult, unused: Array[String]) -> void:
	var played := fight.exchange(result, unused)
	for report: Dictionary in result.card_effects:
		count_blight("card", report.id, "gained", report.corruption)
		if report.id in awards:
			Counts.add(awards[report.id], "later_plays")
	count_blight("enemy", fight.entry.id, "gained", result.corruption_gained - int(played.corruption))
	log_line({"kind": "turn", "room": fight.entry.room, "turn": result.number, "sequence": played.ids,
		"facts": result.metrics, "hero_damage": result.hero_hp_lost, "enemy_damage": result.enemy_hp_lost,
		"hero_blocked": result.hero_block_used, "enemy_blocked": result.enemy_block_used, "card_effects": result.card_effects,
		"carried": result.hero_block_carried, "blight": result.corruption_gained, "continues": result.continues})

func observe(run: DungeonRun) -> void:
	for fact in run.metrics_trace:
		match fact.kind:
			"prepare":
				prepared(fact.id)
			"undo":
				returned(fact.id)
			"room":
				rooms.append(fact)
			"escape":
				fight.close("escaped", fact.hp)
				count_blight("escape", fact.id, "gained", fact.corruption)
			"event_enter", "event_fallback", "offer":
				decisions.append(fact)
			"event", "reward":
				decisions.append(fact)
				record_effect(fact)
		log_line(fact)
	run.metrics_trace.clear()

func record_effect(fact: Dictionary) -> void:
	count_blight(fact.kind, fact.id, "gained", fact.corruption)
	var removed: Array = fact.removed
	var amount := removed.count("corruption")
	if amount > 0:
		count_blight(fact.kind, fact.id, "removed", amount)
		count_blight(fact.kind, fact.id, "hp", fact.hp_cost)
	if fact.kind == "reward" and not str(fact.card).is_empty():
		var award := Counts.bucket(awards, fact.card)
		award.id = fact.id
		award.later_plays = award.get("later_plays", 0)

func count_blight(source: String, id: String, metric: String, amount: int) -> void:
	if amount:
		Counts.add(Counts.bucket(corruption, source + "/" + id), metric, amount)

func finish(run: DungeonRun, seed: int, strategy: String, status: String, reason: String, search: Dictionary) -> Dictionary:
	if fight != null and status != "interrupted":
		fight.finish_pending()
	for id in run.cards:
		Counts.add(Counts.bucket(cards, id), "final_copies")
	if status in ["won", "lost"]:
		rooms.append({"kind": "room", "room": run.room + 1, "id": run.current_room().id,
			"cards": run.cards.size(), "corruption": run.cards.count("corruption"), "terminal": status})
	count_blight("hand", "corruption", "appearances", int(cards.get("corruption", {}).get("hand", 0)))
	var summary := {"seed": str(seed), "difficulty": run.difficulty, "strategy": strategy, "status": status,
		"reason": reason, "phase": P.find_key(run.phase), "room": run.room + 1,
		"cleared_rooms": rooms.size() - int(status == "lost"), "hp": run.hero.hp,
		"deck_size": run.cards.size(), "corruption": run.cards.count("corruption"),
		"boss_reached": false, "boss_blight": -1, "rounds": 0, "escapes": 0, "rewards": 0,
		"combat_hp_loss": 0, "mulligan_free": 0, "mulligan_paid": 0, "mulligan_hp": 0}
	for encounter in fights:
		if encounter.boss:
			summary.boss_reached = true
			summary.boss_blight = encounter.blight_before
		Counts.add(summary, "rounds", encounter.turns)
		Counts.add(summary, "escapes", int(encounter.outcome == "escaped"))
		Counts.add(summary, "combat_hp_loss", int(encounter.get("hero_damage", 0)))
		for key in ["mulligan_free", "mulligan_paid", "mulligan_hp"]:
			Counts.add(summary, key, int(encounter.get(key, 0)))
	for fact in decisions:
		Counts.add(summary, "rewards", int(fact.kind == "reward"))
	summary.merge(search)
	log_line({"kind": "finish", "outcome": summary, "rng_state": str(run.rng.state)})
	return {"run": summary, "cards": cards, "combinations": combinations, "oath": oath,
		"fights": fights, "decisions": decisions, "corruption": corruption, "rooms": rooms, "awards": awards}

func log_line(fact: Dictionary) -> void:
	if trace != null:
		trace.store_line(JSON.stringify(fact))
