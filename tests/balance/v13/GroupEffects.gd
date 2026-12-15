extends RefCounted

const Counts := preload("res://tests/balance/MetricsCount.gd")
const Stats := preload("res://tests/balance/Stats.gd")
const Status := preload("res://game/battle/BattleStatuses.gd")
const RUN_FIELDS := ["rng_end", "random_events_sha256"]
const STATUS_FIELDS := ["id", "target", "attempts", "applied", "failed", "failed_hero_dead",
	"failed_no_hp_loss", "failed_immune", "refreshed", "active_exchanges", "completed_lifecycles",
	"mean_duration", "nominal_damage", "nominal_block", "nominal_energy", "ticks", "immune_ticks",
	"periodic_hp", "lethal_ticks", "phase_transitions", "missed_ticks", "missed_battle_end", "missed_escape"]
const PREPARATION_FIELDS := ["id", "encounters", "exchanges", "safe_windows", "safe_windows_used",
	"created", "refreshed", "used", "disrupted", "unused", "no_target", "used_wait", "disrupted_wait",
	"unused_wait", "mean_used_wait", "bonus_damage", "first_hit_hp", "applied_status", "safe_window_rate",
	"use_rate", "end_before_use_rate"]
const CARD_FIELDS := ["effect_applied", "effect_rate", "played_without_effect", "played_without_preparer",
	"played_against_preparer", "state_nominal_damage", "state_nominal_block", "state_periodic_hp",
	"fights_played", "fights_won", "mean_fight_turns_played", "runs_with_card", "runs_played",
	"runs_won_after_play", "run_win_rate_with_play"]

var statuses := {}
var preparation := {}
var cards := {}
var access := {}

func add(effects: Dictionary) -> void:
	for pair in [[statuses, effects.statuses], [preparation, effects.preparation], [cards, effects.card_effects]]:
		for id: String in pair[1]:
			Counts.sum_into(Counts.bucket(pair[0], id), pair[1][id])
	Counts.sum_into(access, effects.access)

func summarize(group: Dictionary) -> void:
	group.statuses = []
	for id: String in Status.DURATION:
		var row := Counts.bucket(statuses, id)
		row.id = id
		row.target = "hero" if id in Status.HERO else "enemy"
		row.mean_duration = Stats.rate(row.get("duration_sum", 0), row.get("completed_lifecycles", 0))
		group.statuses.append(row)
	group.preparation = []
	for id: String in preparation:
		var row: Dictionary = preparation[id]
		row.id = id
		row.mean_used_wait = Stats.rate(row.get("used_wait", 0), row.get("used", 0))
		row.safe_window_rate = Stats.rate(row.get("safe_windows", 0), row.get("exchanges", 0))
		row.use_rate = Stats.rate(row.get("used", 0), row.get("created", 0))
		row.end_before_use_rate = Stats.rate(row.get("unused", 0), row.get("created", 0))
		group.preparation.append(row)
	for row: Dictionary in group.cards:
		var details: Dictionary = cards.get(row.id, {})
		if details.is_empty():
			continue
		row.merge(details)
		row.effect_rate = Stats.rate(details.get("effect_applied", 0), row.played)
		row.mean_fight_turns_played = Stats.rate(details.get("fight_turns", 0), details.get("fights_played", 0))
		row.run_win_rate_with_play = Stats.rate(details.get("runs_won_after_play", 0), details.get("runs_played", 0))
	group.preparation_access = {
		"first_preparation_enemy": access.get("first_preparation_enemy", 0),
		"disruption_before_first": access.get("disruption_before_first", 0),
	}
	group.preparation_access.rate = Stats.rate(group.preparation_access.disruption_before_first,
		group.preparation_access.first_preparation_enemy)
