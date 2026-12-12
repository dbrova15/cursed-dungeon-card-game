extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const Preparation := preload("res://game/battle/EnemyPreparation.gd")
const Status := preload("res://game/battle/BattleStatuses.gd")
const INTERRUPT := "lab_interrupting_strike"
const CARDS := ["step_back", "lab_counterstrike", "lab_decisive_charge", INTERRUPT, "lab_injuring_strike",
	"lab_break_stance", "lab_deep_cut", "lab_piercing_strike"]

var statuses := {}
var preparation := {}
var cards := {}
var access := {}
var rng_digest := HashingContext.new()
var current_cards := {}
var first_preparer_seen := false
var current_prepares := false
var current_enemy := ""

func _init() -> void:
	rng_digest.start(HashingContext.HASH_SHA256)

func begin(run: DungeonRun) -> void:
	var battle := run.battle
	current_enemy = battle.enemy.id
	current_prepares = battle.enemy.actions.any(func(action: Dictionary) -> bool: return action.has("prepare"))
	current_cards = {}
	if current_prepares and not first_preparer_seen:
		first_preparer_seen = true
		Counts.add(access, "first_preparation_enemy")
		Counts.add(access, "disruption_before_first", int(INTERRUPT in run.cards))
	if current_prepares:
		Counts.add(Counts.bucket(preparation, current_enemy), "encounters")
	rng_point([current_enemy, str(run.rng.state)])

func exchange(result: DungeonBattle.TurnResult, outcome: Dictionary, safe_window: bool) -> void:
	record_statuses(result.status_events)
	record_preparation(result.preparation_events)
	if current_prepares:
		var row := Counts.bucket(preparation, current_enemy)
		Counts.add(row, "exchanges")
		Counts.add(row, "safe_windows", int(safe_window))
		Counts.add(row, "safe_windows_used", int(safe_window and result.metrics.attacked))
	for report: Dictionary in result.card_effects:
		var id: String = report.id
		if id not in CARDS:
			continue
		current_cards[id] = true
		var card := Counts.bucket(cards, id)
		if report.has("status_applied"):
			Counts.add(card, "effect_applied", int(report.status_applied))
			Counts.add(card, "played_without_effect", int(not report.status_applied))
		if report.has("disrupted"):
			Counts.add(card, "effect_applied", int(report.disrupted))
			Counts.add(card, "played_without_effect", int(not report.disrupted))
			Counts.add(card, "played_without_preparer", int(not current_prepares))
			Counts.add(card, "played_against_preparer", int(current_prepares))
	if not result.continues:
		finish_fight(outcome)

func escaped(battle: DungeonBattle, outcome: Dictionary) -> void:
	if battle.statuses != null:
		record_statuses(battle.statuses.drain())
	if battle.preparation != null:
		record_preparation(battle.preparation.drain())
	finish_fight(outcome)

func finish_fight(fight: Dictionary) -> void:
	for id: String in current_cards:
		var card := Counts.bucket(cards, id)
		Counts.add(card, "fights_played")
		Counts.add(card, "fights_won", int(fight.outcome == "won"))
		Counts.add(card, "fight_turns", int(fight.turns))
	current_cards.clear()

func record_statuses(events: Array[Dictionary]) -> void:
	for entry: Dictionary in events:
		var row := Counts.bucket(statuses, entry.id)
		match entry.kind:
			"application":
				var failed: bool = not entry.failure.is_empty()
				Counts.add(row, "attempts")
				Counts.add(row, "applied", int(not failed))
				Counts.add(row, "refreshed", int(entry.refresh))
				Counts.add(row, "failed", int(failed))
				if failed:
					Counts.add(row, "failed_" + entry.failure)
			"active":
				Counts.add(row, "active_exchanges")
			"duration":
				Counts.add(row, "completed_lifecycles")
				Counts.add(row, "duration_sum", entry.value)
			"modifier":
				Counts.add(row, "nominal_" + entry.field, entry.value)
			"tick":
				Counts.add(row, "ticks")
				Counts.add(row, "immune_ticks", int(entry.immune))
				Counts.add(row, "periodic_hp", entry.hp)
				Counts.add(row, "lethal_ticks", int(entry.lethal))
				Counts.add(row, "phase_transitions", int(entry.phase))
			"missed":
				Counts.add(row, "missed_ticks", entry.value)
				Counts.add(row, "missed_" + entry.reason, entry.value)
		if entry.source in CARDS:
			var card := Counts.bucket(cards, entry.source)
			if entry.kind == "modifier":
				Counts.add(card, "state_nominal_" + entry.field, entry.value)
			elif entry.kind == "tick":
				Counts.add(card, "state_periodic_hp", entry.hp)

func record_preparation(events: Array[Dictionary]) -> void:
	for event: Dictionary in events:
		var row := Counts.bucket(preparation, current_enemy)
		Counts.add(row, event.kind)
		if event.kind in ["used", "disrupted", "unused"]:
			Counts.add(row, event.kind + "_wait", event.waited)
		if event.kind == "used":
			Counts.add(row, "bonus_damage", event.damage)
			Counts.add(row, "first_hit_hp", event.hp)
			Counts.add(row, "applied_status", int(event.applied))

func rng_point(values: Array) -> void:
	rng_digest.update((JSON.stringify(values) + "\n").to_utf8_buffer())

func finish(run: DungeonRun, summary: Dictionary, standard: Dictionary) -> Dictionary:
	for id: String in CARDS:
		if not standard.has(id):
			continue
		var card := Counts.bucket(cards, id)
		Counts.add(card, "runs_with_card", int(int(standard[id].get("battle_copies", 0)) > 0))
		if int(standard[id].get("played", 0)) > 0:
			Counts.add(card, "runs_played")
			Counts.add(card, "runs_won_after_play", int(summary.status == "won"))
	summary.rng_end = str(run.rng.state)
	summary.random_events_sha256 = rng_digest.finish().hex_encode()
	return {"statuses": statuses, "preparation": preparation, "card_effects": cards, "access": access}
