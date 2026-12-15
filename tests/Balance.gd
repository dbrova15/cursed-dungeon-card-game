extends Node

const P := DungeonRun.Phase
const COUNT := 100
const COMMAND_LIMIT := 800
const Policy := preload("res://tests/BalancePolicy.gd")

var policy := Policy.new()
var records: FileAccess
var observe_metrics := false

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	if not GameRoot.ready_to_play:
		push_error(Registry.error)
		get_tree().quit(1)
		return
	if not check_tactics():
		push_error("Контрольні тактичні приклади не пройшли.")
		get_tree().quit(1)
		return
	var args := OS.get_cmdline_user_args()
	observe_metrics = OS.get_environment("CURSED_BALANCE_OBSERVE") == "1"
	if not args.is_empty():
		records = FileAccess.open(args[0], FileAccess.WRITE)
		if records == null:
			push_error("Не вдалося відкрити файл вимірювань.")
			get_tree().quit(1)
			return
	var all_interrupted := 0
	for mode: String in ContentCheck.PROFILES:
		for strategy in ["random", "tactical"]:
			var summary := {"wins":0, "losses":0, "interrupted":0, "rounds":0, "corruption_gained":0,
				"corruption_removed":0, "paid_mulligans":0, "escapes":0, "loss_by_enemy":{}, "rewards":{}}
			for run_seed in COUNT:
				record(simulate(run_seed, mode, strategy), summary)
			print("Баланс · %s · %s · %s" % [mode, strategy, JSON.stringify(summary)])
			all_interrupted += int(summary.interrupted)
	print("Баланс завершено · забігів %d · перервано %d" % [COUNT * ContentCheck.PROFILES.size() * 2, all_interrupted])
	get_tree().quit(int(all_interrupted > 0))

func check_tactics() -> bool:
	var probe := DungeonRun.new()
	probe.start(0)
	probe.encounter("enemy_forgotten_slave")
	probe.battle.begin_turn(2)
	probe.hero.hp = 5
	probe.battle.deck.hand.assign(["strike", "empowered_defend", "defend"])
	var breaker := policy.select(probe.battle, "tactical", probe.rng)
	if not (1 in breaker and 2 in breaker):
		return false
	probe.equipment.append("endurance_mark")
	probe.encounter("enemy_bone_hound")
	probe.battle.begin_turn(0)
	probe.hero.hp = 7
	probe.battle.deck.hand.assign(["guarded_step", "dark_resolve", "strike"])
	var mark := policy.select(probe.battle, "tactical", probe.rng)
	if 0 not in mark or 1 not in mark:
		return false
	probe.encounter("enemy_bone_priest")
	probe.battle.begin_turn(1)
	probe.hero.hp = 32
	probe.battle.hp = 12
	probe.battle.deck.hand.assign(["forbidden_technique", "strike", "dark_resolve"])
	var seal := policy.select(probe.battle, "tactical", probe.rng)
	return 0 in seal

func simulate(run_seed: int, mode: String, strategy: String) -> Dictionary:
	var run := DungeonRun.new()
	run.observe_metrics = observe_metrics
	run.start(run_seed, mode)
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed + 28945
	var trial := {"seed":run_seed, "mode":mode, "strategy":strategy, "route":run.route, "battles":[],
		"events":[], "rewards":[], "corruption_gained":0, "corruption_removed":0, "paid_mulligans":0,
		"escapes":0, "rounds":0, "status":"interrupted", "reason":"command_limit"}
	var active: DungeonBattle
	var fight: Dictionary
	var selected_reward := ""
	for step in COMMAND_LIMIT:
		if run.phase in [P.WON, P.LOST]:
			trial.status = "won" if run.phase == P.WON else "lost"
			trial.reason = "hero_hp" if run.phase == P.LOST else "bone_priest_defeated"
			break
		if run.battle != active:
			active = run.battle
			if active != null:
				fight = {"room":run.room + 1, "enemy":active.enemy.id, "hp_before":run.hero.hp,
					"hp_after":run.hero.hp, "corruption_before":run.cards.count("corruption"), "turns":0}
				trial.battles.append(fight)
		var before := run.cards.count("corruption")
		var before_phase := run.phase
		var changed := true
		match run.phase:
			P.ROLL_INTENT:
				run.finish_roll(run.roll_id)
			P.MULLIGAN:
				var indices := policy.replacements(run)
				trial.paid_mulligans += int(not indices.is_empty())
				changed = run.command("keep", indices, run.revision)
			P.PLAY:
				var before_turns := active.turn_history.size()
				changed = play_turn(run, strategy, rng)
				var resolved := active.turn_history.size() - before_turns
				trial.rounds += resolved
				fight.turns += resolved
			P.ESCAPE:
				changed = run.command("flee", null, run.revision)
				trial.escapes += int(changed)
			P.EVENT:
				var choice: String = policy.event_choice(run)
				trial.events.append({"id":run.current_room().id, "choice":choice})
				changed = run.command("event", choice, run.revision)
			P.TARGET:
				changed = run.command("target", policy.target_choice(run), run.revision)
				if changed and not selected_reward.is_empty():
					trial.rewards.append(selected_reward)
					selected_reward = ""
			P.REWARD:
				selected_reward = policy.reward_choice(run)
				changed = run.command("reward", selected_reward, run.revision)
				if changed and run.phase != P.TARGET:
					trial.rewards.append(selected_reward)
					selected_reward = ""
			_:
				changed = false
		var delta := run.cards.count("corruption") - before
		trial.corruption_gained += maxi(0, delta)
		trial.corruption_removed += maxi(0, -delta)
		if active != null and before_phase in [P.ROLL_INTENT,P.MULLIGAN,P.PLAY,P.ESCAPE]:
			fight.hp_after = run.hero.hp
		if not changed:
			trial.reason = "rejected_command"
			break
	trial.phase = P.find_key(run.phase)
	trial.hp = run.hero.hp
	trial.room = run.room + 1
	if run.battle != null:
		trial.final_enemy = run.battle.enemy.id
	return trial

func play_turn(run: DungeonRun, strategy: String, rng: RandomNumberGenerator) -> bool:
	if run.can_escape() and run.hero.hp <= 6 and run.battle.hp >= 12:
		return run.command("escape", null, run.revision)
	var chosen: Array[int] = policy.select(run.battle, strategy, rng)
	for i in chosen.size():
		var index := chosen[i]
		for previous in chosen.slice(0, i):
			index -= int(previous < chosen[i])
		if not run.command("card", index, run.revision):
			return false
	return run.command("end", null, run.revision)

func record(trial: Dictionary, summary: Dictionary) -> void:
	if records:
		records.store_line(JSON.stringify(trial))
	for key in ["rounds", "corruption_gained", "corruption_removed", "paid_mulligans", "escapes"]:
		summary[key] += trial[key]
	for id: String in trial.rewards:
		summary.rewards[id] = int(summary.rewards.get(id, 0)) + 1
	match trial.status:
		"won": summary.wins += 1
		"lost":
			summary.losses += 1
			var id: String = trial.final_enemy
			summary.loss_by_enemy[id] = int(summary.loss_by_enemy.get(id, 0)) + 1
		_:
			summary.interrupted += 1
			print("Перервано · seed %d · %s · %s · %s" % [trial.seed, trial.mode, trial.phase, trial.reason])
