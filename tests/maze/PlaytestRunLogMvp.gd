extends Node

const History := preload("res://game/run/PlaytestRunLog.gd")
const Phase := DungeonRun.Phase

var _directory := "user://playtest-log-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var _run: DungeonRun
var _log: History
var _checks := 0
var _failures := 0

func _ready() -> void:
	verify_maze()
	verify_repeat_and_linear()
	verify_recovery_and_reward()
	verify_boss()
	print("Історія плейтесту · перевірок %d · помилок %d" % [_checks, _failures])
	get_tree().quit(int(_failures > 0))

func verify_maze() -> void:
	if not start_run("maze", 201):
		return
	var files := DirAccess.get_files_at(_directory)
	if not check(files.size() == 1, "Окремий файл з першого входу"):
		return
	var path := _directory.path_join(files[0])
	var start := entries(path)[0] as Dictionary
	check(start.kind == "run_start" and start.seed == "201" and start.layout == "maze"
		and start.generation.metrics.rooms == 17 and start.generation.metrics.min_regular_battles == 5,
		"Seed і метрики лабіринту записані на старті")

	var target := String(_run.maze.links[_run.maze.current_id][0])
	var version := _run.revision
	check(not _run.command("move", _run.maze.level.boss_id, version), "Далекий перехід відхилено")
	check(entries(path).size() == 1, "Відхилена команда не додає запису")
	if not check(_run.command("move", target, version) and _run.finish_room_roll(_run.roll_id),
			"Прийнятий перехід запускає відомий бій seed 201"):
		return
	check(_run.battle.observe_feedback and not _run.battle.observe_metrics, "Бойова презентація збережена")
	var foe: String = _run.battle.enemy.id

	_log.set_paused(true)
	_log.set_paused(true)
	OS.delay_msec(30)
	_log.set_paused(false)
	var paused := events(path, "pause")
	var resumed := events(path, "resume")
	if check(paused.size() == 1 and resumed.size() == 1, "Один запис паузи й відновлення"):
		check(paused[0].active_ms == resumed[0].active_ms and resumed[0].paused_ms >= 20
			and resumed[0].elapsed_ms == resumed[0].active_ms + resumed[0].paused_ms, "Пауза виключена з активного часу")

	start_play()
	if not check(_run.command("escape", null, _run.revision) and _run.command("flee", null, _run.revision),
			"Дозволена втеча"):
		return
	var escaped := events(path, "escape")
	check(escaped.size() == 1 and escaped[0].id == foe
		and escaped[0].return_room_id == _run.maze.level.entrance_id, "Журнал містить ворога й кімнату відступу")
	if not check(_run.command("move", target, _run.revision) and _run.phase == Phase.ROLL_INTENT, "Повторний вхід"):
		return
	start_play()
	_run.hero.hp = 0
	check(_run.command("end", null, _run.revision) and _run.phase == Phase.LOST, "Штатний фінал поразки")
	_log.finish(_run, "closed")
	_log.finish(_run, "closed")
	var ends := events(path, "run_end")
	if check(ends.size() == 1, "Термінальний запис створюється рівно один раз"):
		var summary := ends[0] as Dictionary
		check(summary.result == "lost" and summary.room_id == target and summary.last_encounter == foe
			and summary.counts.battles_started == 2 and summary.counts.escapes == 1,
			"Підсумок поразки з двома спробами та однією втечею")
		check(summary.progress.steps == 3 and summary.progress.repeat_steps == 2
			and summary.progress.rooms_visited == 2 and summary.progress.rooms_resolved == 1,
			"Підсумок унікальних кімнат і повторних переходів")
	check(events(path, "battle_lost").size() == 1 and events(path, "battle_started").size() == 2
		and events(path, "move").size() == 2, "Хронологія боїв і переходів")

func verify_repeat_and_linear() -> void:
	var initial_files := DirAccess.get_files_at(_directory)
	if not start_run("maze", 201):
		return
	_log.finish(_run, "restarted")
	_log.finish(_run, "closed")
	var new_files := DirAccess.get_files_at(_directory)
	if check(new_files.size() == 2, "Однаковий seed створює окремі журнали"):
		var new_name := new_files[0] if new_files[1] in initial_files else new_files[1]
		var path := _directory.path_join(new_name)
		var summary := events(path, "run_end")
		check(summary.size() == 1 and summary[0].result == "restarted", "Перезапуск не перезаписує поразку")
	if not start_run("linear", 201):
		return
	_log.finish(_run, "returned_to_menu")
	var files := DirAccess.get_files_at(_directory)
	check(files.size() == 3, "Лінійні забіги мають власну історію")
	for file in files:
		var rows := entries(_directory.path_join(file))
		if rows[0].layout == "linear":
			check(rows[-1].result == "returned_to_menu" and rows[0].rooms == 8
				and rows[-1].counts.battles_started == 1 and rows[-1].progress.rooms_visited == 1,
				"Лінійний журнал містить вступний бій і причину виходу")
			var blocked_log := History.new()
			check(blocked_log.start(_run, _directory.path_join(file)) != OK and _run.hero.hp > 0,
				"Непридатний шлях журналу не змінює стан гри")
			return
	check(false, "Знайдено лінійний журнал")

func verify_recovery_and_reward() -> void:
	var existing := DirAccess.get_files_at(_directory)
	if not start_run("linear", 201):
		return
	_run.route[1] = {"kind": "event", "id": "dim_stream", "risky": false}
	start_play()
	_run.battle.hp = 0
	_run.hero.add_block(100)
	_run.command("end", null, _run.revision)
	if not check(_run.phase == Phase.REWARD and not _run.reward_ids.is_empty(), "Штатна пропозиція нагород"):
		return
	var reward := _run.reward_ids[0]
	_run.command("reward", reward, _run.revision)
	if _run.phase == Phase.TARGET:
		var candidates := RunChoices.candidates(_run.cards, _run.selection_effects)
		_run.command("target", [candidates[0]], _run.revision)
	if not check(_run.phase == Phase.EVENT, "Нагорода завершила кімнату й відкрила подію"):
		return
	_run.hero.hp = _run.hero.hp_max - 7
	check(_run.command("event", "drink", _run.revision), "Прийнято рішення біля Струмка")
	_log.finish(_run, "closed")
	for file in DirAccess.get_files_at(_directory):
		if file in existing:
			continue
		var path := _directory.path_join(file)
		var reward_rows := events(path, "reward")
		var event_rows := events(path, "event")
		var summary := events(path, "run_end")
		check(reward_rows.size() == 1 and reward_rows[0].id == reward
			and summary[0].counts.rewards_claimed == 1, "Журнал фіксує отриману нагороду")
		check(event_rows.size() == 1 and event_rows[0].id == "dim_stream" and event_rows[0].heal == 5
			and event_rows[0].choice == "drink" and summary[0].counts.recovery_visits == 1
			and summary[0].counts.recovery_choices == 1 and summary[0].counts.healing_received >= 5,
			"Журнал фіксує вибір і фактичне лікування")
		return
	check(false, "Знайдено журнал події")

func verify_boss() -> void:
	var existing := DirAccess.get_files_at(_directory)
	if not start_run("linear", 201):
		return
	_run.room = _run.route.size() - 1
	_run.add_corruption(2)
	_run.encounter(_run.rules.boss)
	start_play()
	_run.battle.seal = false
	_run.battle.hp = 0
	_run.hero.add_block(100)
	check(_run.command("end", null, _run.revision) and _run.phase == Phase.WON, "Штатна перемога над босом")
	for file in DirAccess.get_files_at(_directory):
		if file in existing:
			continue
		var path := _directory.path_join(file)
		var summary := events(path, "run_end")
		check(summary.size() == 1 and summary[0].result == "won" and summary[0].boss.id == "enemy_bone_priest"
			and summary[0].boss.corruption == 2 and summary[0].boss.active_ms <= summary[0].active_ms
			and summary[0].counts.battles_won == 1, "Фінал записує перемогу, час і Скверну при вході до боса")
		return
	check(false, "Знайдено журнал перемоги")

func start_run(layout: String, seed_value: int) -> bool:
	_run = DungeonRun.new(true, layout)
	_run.record_history = true
	if not check(_run.start(seed_value, "hardcore"), "Початковий стан " + layout):
		return false
	_log = History.new()
	if not check(_log.start(_run, _directory) == OK, "Відкрито журнал " + layout):
		return false
	_run.history_committed.connect(capture)
	return true

func start_play() -> void:
	_run.finish_roll(_run.roll_id)
	_run.command("keep", [], _run.revision)

func capture() -> void:
	_log.capture(_run)

func entries(path: String) -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var entry: Variant = JSON.parse_string(line)
		if entry is Dictionary:
			data.append(entry)
		else:
			check(false, "Не вдалося прочитати запис JSONL")
	return data

func events(path: String, kind: String) -> Array[Dictionary]:
	return entries(path).filter(func(event: Dictionary) -> bool: return event.kind == kind)

func check(condition: bool, context: String) -> bool:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(context)
	return condition
