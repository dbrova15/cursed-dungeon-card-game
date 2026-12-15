extends RefCounted

const View := preload("res://tests/balance/DecisionView.gd")
const Search := preload("res://tests/balance/TurnSearch.gd")
const Strategy := preload("res://tests/balance/Strategies.gd")
const Metrics := preload("res://tests/balance/RunMetrics.gd")
const P := DungeonRun.Phase

var run: DungeonRun
var policy: Strategy
var metrics: Metrics
var limits: Dictionary
var search := {"forecasts": 0, "limited_turns": 0}

func play(seed: int, difficulty: String, strategy: String, options: Dictionary, trace: FileAccess = null) -> Dictionary:
	run = DungeonRun.new()
	run.observe_metrics = true
	run.observe_reward_pool = options.get("v131", false)
	if not run.start(seed, difficulty):
		return {}
	policy = Strategy.new(strategy, seed, options.get("v13", false))
	metrics = Metrics.new(run, trace, policy.v13, run.observe_reward_pool)
	limits = options
	search = {"forecasts": 0, "limited_turns": 0}
	var reason := "command_limit"
	for step in int(limits.command_limit):
		if run.phase in [P.WON, P.LOST]:
			break
		if not advance():
			reason = "rejected:" + str(P.find_key(run.phase))
			break
		metrics.observe(run)
	var status := "won" if run.phase == P.WON else "lost" if run.phase == P.LOST else "interrupted"
	return metrics.finish(run, seed, strategy, status, reason if status == "interrupted" else "", search)

func advance() -> bool:
	match run.phase:
		P.ROLL_INTENT:
			metrics.begin_battle(run)
			var revision := run.revision
			run.finish_roll(run.roll_id)
			if run.revision == revision:
				return false
			metrics.start_turn()
			return true
		P.MULLIGAN:
			return mulligan()
		P.PLAY:
			return exchange()
		P.ESCAPE:
			return send("flee")
		P.EVENT:
			var choice := policy.option(View.run_state(run), View.event_options(run))
			return not choice.is_empty() and send("event", choice.id)
		P.REWARD:
			var choice := policy.option(View.run_state(run), View.reward_options(run, run.observe_reward_pool))
			return not choice.is_empty() and send("reward", run.reward_ids[int(choice.slot)])
		P.TARGET:
			return send("target", policy.target(View.run_state(run), View.target_options(run)))
	return false

func mulligan() -> bool:
	var battle := run.battle
	var indices := policy.mulligan(View.mulligan_state(run, policy.v13), View.mulligan_options(battle))
	var preview := battle.mulligan_preview(indices)
	var hand := battle.deck.hand.duplicate()
	if not send("keep", indices):
		return false
	metrics.mulligan(hand, indices, preview)
	return true

func exchange() -> bool:
	var battle := run.battle
	var view := View.battle_state(run, policy.v13)
	var order: Array
	var forecast := {}
	if policy.id == "random":
		order = policy.random_order(view)
	else:
		var tactical := policy.id == "tactical"
		var result := Search.choose(battle, view, policy,
			int(limits.tactical_budget if tactical else limits.regular_budget),
			int(limits.tactical_width if tactical else limits.regular_width))
		order = result.order
		forecast = result.forecast
		search.forecasts += int(result.evaluated)
		search.limited_turns += int(result.limited)
	if policy.flee(view, forecast):
		return send("escape")
	var prepared: Array = []
	metrics.observe_planning(battle)
	for index: int in order:
		var at := Search.adjusted_index(index, prepared)
		if not send("card", at):
			return false
		prepared.append(index)
	metrics.observe(run)
	var discarded := battle.deck.hand.duplicate()
	if not send("end"):
		return false
	metrics.exchange(battle.turn_history.back(), discarded)
	return true

func send(action: String, value: Variant = null) -> bool:
	return run.command(action, value, run.revision)
