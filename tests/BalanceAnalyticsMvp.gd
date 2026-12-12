extends Node

const Aggregate := preload("res://tests/balance/Aggregate.gd")
const Compare := preload("res://tests/balance/Compare.gd")
const Metrics := preload("res://tests/balance/RunMetrics.gd")
const Reports := preload("res://tests/balance/Reports.gd")
const Search := preload("res://tests/balance/TurnSearch.gd")
const Settings := preload("res://tests/balance/Settings.gd")
const Simulation := preload("res://tests/balance/Simulation.gd")
const Stats := preload("res://tests/balance/Stats.gd")
const Strategy := preload("res://tests/balance/Strategies.gd")
const View := preload("res://tests/balance/DecisionView.gd")
const P := DungeonRun.Phase
const GUARD := "enemy_rotting_guard"

var checks := 0
var failures := 0

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	verify_combinations()
	verify_oath_and_mulligan()
	verify_priest()
	verify_nested_effects()
	verify_visibility()
	verify_reproducibility()
	verify_observation_isolation()
	verify_reports()
	print("Аналітика балансу · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func make_battle(enemy: String, hand: Array[String], action := 0) -> DungeonRun:
	var run := DungeonRun.new()
	run.observe_metrics = true
	run.start(17, "normal")
	run.encounter(enemy)
	run.face = action * 2 + 1
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(hand)
	return run

func send(run: DungeonRun, action: String, value: Variant = null) -> bool:
	return run.command(action, value, run.revision)

func keep(run: DungeonRun, indices: Array = []) -> Metrics:
	var metrics := Metrics.new(run)
	metrics.begin_battle(run)
	metrics.start_turn()
	var hand := run.battle.deck.hand.duplicate()
	var preview := run.battle.mulligan_preview(indices)
	check(send(run, "keep", indices), "Тестова рука підтверджена")
	metrics.mulligan(hand, indices, preview)
	return metrics

func resolve(run: DungeonRun, metrics: Metrics, order: Array) -> DungeonBattle.TurnResult:
	var played := []
	for index: int in order:
		check(send(run, "card", Search.adjusted_index(index, played)), "Тестову карту підготовлено")
		played.append(index)
	metrics.observe(run)
	var battle := run.battle
	var unused := battle.deck.hand.duplicate()
	check(send(run, "end"), "Тестовий обмін завершено")
	var result := battle.turn_history.back() as DungeonBattle.TurnResult
	metrics.exchange(result, unused)
	metrics.observe(run)
	return result

func verify_combinations() -> void:
	var cases := [
		[["vow", "strike"], 0, 9, 3, 2, 0, 0, 0],
		[["vow", "lunge"], 2, 9, 3, 2, 0, 0, 0],
		[["defend", "oath_strike"], 0, 11, 5, 2, 0, 0, 0],
		[["guarded_step", "restrained_step"], 0, 0, 12, 2, 1, 1, 0],
		[["dark_resolve", "step_back"], 0, 0, 0, 1, 2, 0, 1],
		[["vow", "vow", "strike"], 0, 12, 6, 3, 0, 0, 0],
	]
	for item: Array in cases:
		var ids: Array[String] = []
		ids.assign(item[0])
		var run := make_battle(GUARD, ids)
		run.battle.block = item[1]
		var metrics := keep(run)
		resolve(run, metrics, range(ids.size()))
		var combo: Dictionary = metrics.combinations[">".join(ids)]
		check(combo.uses == 1 and combo.hp_damage == item[2] and combo.block == item[3] and combo.energy == item[4]
			and combo.draw_planned == item[5] and combo.energy_planned == item[6] and combo.blight == item[7],
			"Контрольна комбінація " + ">".join(ids))
		if "dark_resolve" in ids:
			run.finish_roll(run.roll_id)
			metrics.start_turn()
			check(metrics.cards.dark_resolve.draw_received_min == 2 and metrics.cards.dark_resolve.draw_received_max == 2
				and metrics.cards.step_back.draw_planned == 0, "Добір лімітується двома картами й належить фактичному джерелу")

	var overkill := make_battle(GUARD, ["defend", "empowered_strike", "corruption"])
	overkill.battle.hp = 5
	overkill.battle.block = 2
	var exact := keep(overkill)
	check(send(overkill, "card", 0) and send(overkill, "undo", 0), "Можна підготувати й повернути Захист")
	exact.observe(overkill)
	var result := resolve(overkill, exact, [2, 0])
	var strike: Dictionary = exact.cards.empowered_strike
	check(strike.overkill == 2 and strike.enemy_block_damage == 2 and strike.hp_damage == 5 and result.hero_hp_lost == 2,
		"Надлишок, блок ворога, шкода HP і відповідь розділені")
	check(exact.cards.defend.prepared == 2 and exact.cards.defend.returned == 1 and exact.cards.defend.played == 1
		and exact.cards.corruption.discarded_unused == 1, "Підготовка, повернення, розіграш і скид рахуються окремо")

func verify_oath_and_mulligan() -> void:
	var run := make_battle(GUARD, ["guarded_step", "restrained_step"])
	var metrics := keep(run)
	resolve(run, metrics, [0, 1])
	run.finish_roll(run.roll_id)
	metrics.start_turn()
	check(metrics.oath.carried == 3 and metrics.oath.activations == 1 and metrics.oath.with_guarded_step == 1
		and metrics.cards.guarded_step.bonus_energy_received == 1, "Клятва переносить три блоки, Крок дає одну енергію")
	resolve(run, metrics, [])
	check(metrics.oath.absorbed_min == 3 and metrics.oath.absorbed_max == 3 and metrics.oath.unused_max == 0,
		"Без нового блоку підтверджено поглинання всього перенесеного залишку")
	check(metrics.oath.energy_no_play == 1 and metrics.oath.energy_with_play == 4,
		"Залишок енергії розрізняє можливість зіграти карту")
	var replace := make_battle(GUARD, ["corruption", "strike", "defend", "lunge", "vow"])
	var replaced := keep(replace, [0, 1, 2, 3])
	check(replaced.fight.entry.mulligan_free == 2 and replaced.fight.entry.mulligan_paid == 2
		and replaced.fight.entry.mulligan_hp == 4 and replaced.cards.corruption.mulligan == 1 and replace.hero.hp == 28,
		"Заміна двох безкоштовних і двох платних карт коштує 4 HP")
	check(replaced.corruption["mulligan/corruption"].hp == 2, "Вартість платної заміни Скверни відокремлено")
	var fatal := make_battle(GUARD, ["guarded_step"])
	fatal.hero.hp = 1
	var lost := keep(fatal)
	resolve(fatal, lost, [0])
	check(lost.cards.guarded_step.energy_lost_battle_end == 1, "Запланована енергія фіксується навіть у смертельному обміні")
	var suspended := make_battle(GUARD, ["guarded_step"])
	var partial := keep(suspended)
	resolve(suspended, partial, [0])
	partial.finish(suspended, 17, "tactical", "interrupted", "command_limit", {})
	check(partial.cards.guarded_step.energy_planned == 1
		and not partial.cards.guarded_step.has("energy_lost_battle_end"), "Переривання не зараховує бонус як втрачений у бою")

func verify_priest() -> void:
	var run := make_battle("enemy_bone_priest", ["strike"], 2)
	run.battle.hp = 5
	var metrics := keep(run)
	var first := resolve(run, metrics, [0])
	check(first.seal_broken and first.metrics.phase == "I" and metrics.fight.entry.phase_ii_hp == 18
		and metrics.corruption["enemy/enemy_bone_priest"].gained == 1, "Перехід Жерця й джерело Скверни після фази I")
	run.face = 5
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["strike"])
	metrics.start_turn()
	resolve(run, metrics, [0])
	check(run.phase == P.LOST and metrics.fight.entry.double_death
		and metrics.fight.entry.phase == "II" and metrics.fight.entry.phase_turns == {"I": 1, "II": 1},
		"Одночасна загибель фіксується як поразка у II фазі")

func verify_nested_effects() -> void:
	var run := DungeonRun.new()
	run.observe_metrics = true
	run.start(19, "hardcore")
	run.route[1] = {"kind": "event", "id": "forgotten_diary", "risky": true}
	run.route[2] = {"kind": "event", "id": "temple", "risky": true}
	run.route[3] = {"kind": "battle", "id": GUARD}
	run.rules = run.rules.duplicate()
	run.rules.rewards = ["purification_scroll"]
	var metrics := Metrics.new(run)
	run.next_room()
	metrics.observe(run)
	check(run.phase == P.REWARD and run.reward_ids == ["purification_scroll"]
		and metrics.corruption["event/forgotten_diary"].gained == 2,
		"Примусовий Щоденник записує Скверну перед пропозицією")
	var offer: Dictionary = metrics.decisions.back()
	check(offer.kind == "offer" and offer.available == ["purification_scroll"] and offer.offered == offer.available,
		"Для пулу з однієї нагороди збережено точні позиції до й після вибірки")
	check(send(run, "reward", "purification_scroll"), "Сувій у вкладеному переході застосувався")
	metrics.observe(run)
	check(metrics.corruption["reward/purification_scroll"].removed == 1
		and metrics.corruption["event/temple"].removed == 1
		and metrics.corruption["event/temple"].hp == 4 and run.hero.hp == 28,
		"Сувій і примусовий Храм мають різні джерела очищення в одному переході")
	check(metrics.rooms.size() == 3 and metrics.rooms[1].corruption == 1 and metrics.rooms[2].corruption == 0,
		"Зрізи кімнат відображають колоду до наступної вкладеної події")

func verify_visibility() -> void:
	var first := make_battle(GUARD, ["strike", "defend", "vow", "corruption"])
	var second := make_battle(GUARD, ["strike", "defend", "vow", "corruption"])
	second.battle.deck.draw_pile.reverse()
	second.route[2] = {"kind": "battle", "id": "enemy_bone_priest"}
	second.face = 6
	second.rng.state = 3227
	var a := View.battle_state(first)
	var b := View.battle_state(second)
	var policy := Strategy.new("tactical", 17)
	var before_rng := first.rng.state
	var before_hand := first.battle.deck.hand.duplicate()
	check(a == b and Search.choose(first.battle, a, policy, 80, 12) == Search.choose(second.battle, b, policy, 80, 12),
		"Приховані кімнати, карти й RNG не змінюють прогнозу або рішення")
	check(first.rng.state == before_rng and first.battle.deck.hand == before_hand and first.battle.turn_history.is_empty(),
		"Прогноз не змінює бойовий стан і RNG")
	first.reward_ids.assign(["blade", "rest", "hollow_gaze"])
	second.reward_ids.assign(["purified_vow", "bitter_potion", "endurance_mark"])
	check(View.reward_options(first) == [{"slot": 0}, {"slot": 1}, {"slot": 2}]
		and View.reward_options(first) == View.reward_options(second), "Закриті нагороди відкривають стратегії лише індекси")
	check(BattlePreview.calculate(first.battle, [0, 0]).is_empty()
		and BattlePreview.calculate(first.battle, [3]).is_empty(), "Прогноз відсіює дублікати й Скверну")

func verify_reproducibility() -> void:
	for strategy: String in Strategy.IDS:
		var a := Simulation.new().play(17, "normal", strategy, Settings.LIMITS)
		var b := Simulation.new().play(17, "normal", strategy, Settings.LIMITS)
		check(a == b and a.run.status in ["won", "lost"], "Детермінований забіг без відхилених команд · " + strategy)
		var gained := 0
		var removed := 0
		for source: Dictionary in a.corruption.values():
			gained += int(source.get("gained", 0))
			removed += int(source.get("removed", 0))
		check(gained - removed == a.run.corruption, "Підсумок Скверни дорівнює сумі джерел · " + strategy)
		if strategy == "random":
			check(a.run.forecasts == 0, "Random не викликає прогнозу")
	check(Settings.parse(["--seed", "-42"]).seed_start == -42
		and Settings.parse(["--runs", "0"]).has("error") and Settings.parse(["--trace"]).has("error"),
		"CLI підтримує від’ємний seed і відхиляє суперечливі параметри")

func verify_observation_isolation() -> void:
	var plain := play_observation_fixture(false)
	var observed := play_observation_fixture(true)
	check(plain.rng.state == observed.rng.state and plain.route == observed.route and plain.cards == observed.cards,
		"Телеметрія зберігає стан RNG, маршрут і колоду після бойових та подієвих команд")
	check(plain.hero.hp == observed.hero.hp and plain.phase == observed.phase
		and plain.revision == observed.revision and plain.reward_ids == observed.reward_ids
		and plain.metrics_trace.is_empty() and not observed.metrics_trace.is_empty(),
		"Телеметрія зберігає HP, ревізію й запропоновані нагороди")

func play_observation_fixture(enabled: bool) -> DungeonRun:
	var run := DungeonRun.new()
	run.observe_metrics = enabled
	run.start(413, "normal")
	run.route[1] = {"kind": "event", "id": "forgotten_diary", "risky": true}
	run.finish_roll(run.roll_id)
	check(send(run, "keep", []) and send(run, "card", 0) and send(run, "undo", 0) and send(run, "end"),
		"Бойові команди допустимі за observe_metrics=" + str(enabled))
	run.finish_roll(run.roll_id)
	check(send(run, "escape") and send(run, "flee") and run.phase == P.REWARD,
		"Втеча та примусовий Щоденник відкривають нагороду за observe_metrics=" + str(enabled))
	return run

func verify_reports() -> void:
	var simulation := Simulation.new().play(17, "normal", "tactical", Settings.LIMITS)
	var aggregate := Aggregate.new("normal", "tactical")
	aggregate.add(simulation)
	var group := aggregate.summarize()
	var meta := {"git_sha": "x", "godot": "4.7", "simulator": "1", "schema": 1, "strategy_versions": {},
		"decision_sha256": {}, "limits": {}, "seed_first": "17", "seed_last": "17", "seed_count": 1,
		"elapsed_seconds": 1.0, "thresholds": Settings.DIAGNOSTICS}
	var before := {"metadata": meta, "groups": [group], "diagnostics": []}
	var after := before.duplicate(true)
	after.groups[0].win_rate = 0.75
	after.groups[0].cards[0].play_rate = 1.0
	var comparison := Compare.compare(before, after)
	check(comparison.compatible and is_equal_approx(comparison.groups[0].win_rate.delta, 0.75 - float(group.win_rate)),
		"Порівняння сумісних серій обчислює відому дельту")
	after.metadata.seed_first = "18"
	check(not Compare.compare(before, after).compatible and "seed_first" in Compare.compare(before, after).warnings,
		"Порівняння виявляє різні seed")
	after.metadata = meta.duplicate()
	after.metadata.decision_sha256 = {"strategy": "new"}
	check(not Compare.compare(before, after).compatible, "Зміна політики робить серії несумісними")
	check(Stats.rate(0, 0) == null and Stats.describe([]).mean == null
		and Stats.wilson(0, 0) == null and is_equal_approx(Stats.wilson(50, 100)[0], 0.4038315),
		"Нульові знаменники й інтервал Вілсона")
	check(Stats.describe([1, 2, 3, 4, 5]).median == 3.0 and is_equal_approx(Stats.describe([1, 2, 3, 4, 5]).p90, 4.6),
		"Контрольні медіана й перцентиль")
	var path := "user://balance-report-check-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var writer := Reports.new(path)
	check(writer.open() == OK, "Відкрито вісім CSV")
	if writer.outputs.is_empty():
		return
	var title := "Назва, \"лапки\"\nнаступний рядок"
	writer.write_row("events", {"name": title}, group)
	writer.write_run(simulation.run)
	writer.write_group(group)
	check(writer.finish(before) == OK and FileAccess.file_exists(path.path_join("summary.md")), "Експортовано JSON та Markdown")
	var file := FileAccess.open(path.path_join("events.csv"), FileAccess.READ)
	if file != null:
		var names := file.get_csv_line()
		var row := file.get_csv_line()
		check(names.size() == row.size() and row[names.find("name")] == title, "CSV зберігає кому, лапки й новий рядок")
	check(Compare.read_series(path).groups[0].difficulty == "normal", "JSON повторно читається")
