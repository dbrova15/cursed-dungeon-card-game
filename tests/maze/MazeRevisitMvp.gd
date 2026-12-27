extends Node

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Revisit := preload("res://game/run/maze/MazeRevisit.gd")
const Checkpoint := preload("res://game/run/maze/MazeCheckpoint.gd")
const Progress := preload("res://game/run/maze/MazeProgress.gd")
const Fallback := preload("res://game/run/maze/MazeFallback.gd")
const Validator := preload("res://game/run/maze/MazeValidator.gd")
const Log := preload("res://game/run/PlaytestRunLog.gd")
const Phase := DungeonRun.Phase
const ALTAR := "r_1_4"
const JUNCTION := "r_2_4"
const STREAM := "r_3_4"
const BEYOND := "r_3_3"
const OFFERING := "bone_altar_offering"

var checks := 0
var failures := 0

func _ready() -> void:
	for face in range(1, 7):
		verify_face(face)
	verify_face(6, "temple")
	verify_early_return()
	verify_bypass()
	print("Повторні зустрічі · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_face(face: int, site := "bone_altar") -> void:
	var run := prepare_return(face, site)
	if run == null:
		return
	var label := "%d · %s" % [face, site]
	var room: Dictionary = run.maze.level.rooms[ALTAR]
	var primary: Dictionary = room.interaction.duplicate(true)
	var complete := run.maze.resolved_count
	var snapshot := run.encode_maze_checkpoint()
	var result := decode(snapshot, run)
	if not check(result.error.is_empty(), "Підготовлений кидок зберігся · " + label):
		return
	check(Revisit.is_due(result.progress.level.rooms[ALTAR], result.progress.resolved_count),
		"Готовність відновлено · " + label)
	var pool_state := run.maze.pool.rng.state
	var battle_state := run.rng.state
	var log := Log.new()
	var directory := "user://revisit-mvp/%s-%s" % [face, site]
	run.record_history = true
	check(log.start(run, directory) == OK, "Журнал відкрито · " + label)
	run.history_committed.connect(log.capture.bind(run))
	run.get_visible_map()
	if not check(move(run, ALTAR) and run.phase == Phase.ROOM_REVEAL and run.maze.reveal_face() == face,
			"Правильна грань повторного d6 · " + label):
		return
	check(run.maze.pool.rng.state == pool_state and run.rng.state == battle_state and room.roll == 4,
		"Окремий RNG і первинний d6 · " + label)
	var token := run.roll_id
	check(not run.finish_room_roll(token - 1) and not move(run, JUNCTION), "Застарілий кидок і рух відхилені · " + label)
	check(run.finish_room_roll(token) and not run.finish_room_roll(token), "Результат застосовано один раз · " + label)
	if face in [4, 5]:
		verify_battle(run, room, label)
	elif face == 6 and site == "bone_altar":
		check(run.phase == Phase.EVENT and run.current_room().id == OFFERING,
			"Свіже підношення біля того самого вівтаря")
		check(run.command("event", "inspect", run.revision) and room.revisit.choice == "inspect",
			"Огляд завершує локальну подію")
	else:
		check(run.phase == Phase.EXPLORATION and room.revisit.enemy_id.is_empty() and room.revisit.event_id.is_empty(),
			"Обстановка без змін · " + label)
	check(run.phase == Phase.EXPLORATION and run.reward_ids.is_empty() and room.interaction == primary
		and run.maze.resolved_count == complete, "Первинна взаємодія, нагорода і прогрес збережені · " + label)
	check(decode(run.encode_maze_checkpoint(), run).error.is_empty(), "Завершена перевірка читається · " + label)
	check(move(run, JUNCTION) and move(run, ALTAR) and run.phase == Phase.EXPLORATION and room.revisit.face == face,
		"На наступному вході другого кидка немає · " + label)
	log.finish(run, "closed")
	run.history_committed.disconnect(log.capture.bind(run))
	var rolls := 0
	for path in DirAccess.get_files_at(directory):
		var rows := FileAccess.get_file_as_string(directory.path_join(path)).strip_edges().split("\n")
		for line in rows:
			var row: Dictionary = JSON.parse_string(line)
			if row.kind == "room_revisit":
				rolls += int(row.room_id == ALTAR and row.roll == face)
	check(rolls == 1, "Один запис повторного кидка в JSONL · " + label)

func verify_battle(run: DungeonRun, room: Dictionary, label: String) -> void:
	if not check(run.battle != null and room.revisit.enemy_id == run.battle.enemy.id
			and run.maze.reveal_face() == room.revisit.face, "Новий ворог біля вівтаря · " + label):
		return
	var enemy: String = run.battle.enemy.id
	start_play(run)
	var corruption := run.cards.count("corruption")
	var price := run.escape_price()
	check(run.command("escape", null, run.revision) and run.command("flee", null, run.revision)
		and run.maze.current_id == JUNCTION and run.cards.count("corruption") == corruption + price
		and room.revisit.stage == "pending_battle", "Втеча до сусідньої кімнати зі штатною ціною · " + label)
	var snapshot := run.encode_maze_checkpoint()
	var pending := decode(snapshot, run)
	if check(pending.error.is_empty(), "Відкладена зустріч читається · " + label):
		check(pending.progress.level.rooms[ALTAR].revisit.enemy_id == enemy,
			"Контрольна точка зберігає ворога · " + label)
	var corrupt := snapshot.duplicate(true)
	for entry in corrupt.rooms:
		if entry.id == ALTAR:
			entry.revisit.face = 1
	check(decode(corrupt, run).error == "progress", "Пошкоджений повторний кидок відхиляється · " + label)
	if check(move(run, ALTAR) and run.phase == Phase.ROLL_INTENT and run.battle.enemy.id == enemy,
			"Повторний вхід одразу запускає того самого ворога · " + label):
		check(defeat(run), "Бій завершується через штатну команду · " + label)

func verify_early_return() -> void:
	var run := prepare_return(1, "bone_altar", true)
	if run == null:
		return
	var room: Dictionary = run.maze.level.rooms[ALTAR]
	check(move(run, ALTAR) and room.revisit.is_empty() and room.last_visit_resolved == run.maze.resolved_count,
		"Візит після двох нових кімнат відраховує поріг заново")
	var snapshot := run.encode_maze_checkpoint()
	snapshot.schema_version = Checkpoint.ORIGINAL_VERSION
	snapshot.config.erase("revisit_events")
	for saved in snapshot.rooms:
		saved.erase("last_visit_resolved")
		saved.erase("revisit")
	var legacy := decode(snapshot, run)
	if check(legacy.error.is_empty(), "Знімок версії 1 читається"):
		check(not legacy.progress.revisits_enabled
			and Checkpoint.encode(legacy.progress, run.rng, run.rules.dungeon_id, run.difficulty).schema_version == 1,
			"Знімок v1 зберігає первинні правила")
	check(not Revisit.is_due(run.maze.level.rooms[STREAM], run.maze.resolved_count + 10)
		and not Revisit.is_due(run.maze.level.rooms[run.maze.level.entrance_id], run.maze.resolved_count + 10)
		and not Revisit.is_due(run.maze.level.rooms[run.maze.level.boss_id], run.maze.resolved_count + 10),
		"Вхід, відновлення і бос лишаються стабільними")

func verify_bypass() -> void:
	var run := prepare_return(4, "bone_altar")
	if run == null:
		return
	run.maze.pool.event_deck.assign(["temple"])
	if not check(complete_room(run, "r_2_5"), "Пройдено іншою гілкою циклу"):
		return
	check(due(run) and move(run, "r_1_5") and run.maze.level.rooms[ALTAR].revisit.is_empty(),
		"Обхід веде у ту саму кімнату, кидок біля вівтаря лишився доступним")

func prepare_return(face: int, site: String, early := false) -> DungeonRun:
	var run := DungeonRun.new(true, "maze")
	if not check(run.start(221, "hardcore"), "Старт тестового лабіринту"):
		return null
	var level := Fallback.build(true)
	var validation := Validator.validate(level, run.rules.maze, true)
	var seed_value := -1
	for candidate in 1024:
		if Revisit.generate(candidate, ALTAR, "", run.rules.enemies, {}).face == face:
			seed_value = candidate
			break
	if not check(seed_value >= 0, "Є тестовий seed для грані %d" % face):
		return null
	run.maze = Progress.new({"level": level, "links": validation.links, "metrics": validation.metrics,
		"attempts": 1, "fallback": true, "rejected": {}, "level_seed": seed_value, "encounter_seed": 221},
		run.rules, 221, true)
	run.maze.begin()
	run.maze.pool.event_deck.assign([site])
	for id in ["r_1_6", "r_1_5", ALTAR, JUNCTION, STREAM]:
		if not check(complete_room(run, id), "Первинне завершення · " + id):
			return null
	check(not due(run), "Дві вперше завершені кімнати ще не позначають вівтар")
	if not early and not check(complete_room(run, BEYOND) and move(run, STREAM), "Третя кімната і повернення"):
		return null
	check(due(run) == not early, "Застаріла обстановка позначена від порога три")
	if not check(move(run, JUNCTION) and run.phase == Phase.EXPLORATION, "Повернення до розвилки"):
		return null
	return run

func complete_room(run: DungeonRun, id: String) -> bool:
	if not move(run, id):
		return false
	if run.phase == Phase.ROOM_REVEAL:
		run.finish_room_roll(run.roll_id)
	if run.phase == Phase.EVENT:
		var event := Registry.get_event(run.current_room().id)
		var choice := "pass_altar" if event.id == "bone_altar" else String(event.safe)
		var forced := run.needs_forced_event_confirmation()
		if not run.command("confirm_event" if forced else "event", null if forced else choice, run.revision):
			return false
	if run.phase == Phase.ROLL_INTENT and not defeat(run):
		return false
	if run.phase == Phase.REWARD:
		for id_reward in run.reward_ids:
			if run.reward_available(id_reward) and run.command("reward", id_reward, run.revision):
				break
		if run.phase == Phase.TARGET:
			run.command("target", [RunChoices.candidates(run.cards, run.selection_effects)[0]], run.revision)
	return run.phase == Phase.EXPLORATION

func due(run: DungeonRun) -> bool:
	return run.get_visible_map().nodes.any(
		func(node: Dictionary) -> bool: return node.id == ALTAR and node.get("revisit_due", false))

func move(run: DungeonRun, id: String) -> bool:
	return run.command("move", id, run.revision)

func start_play(run: DungeonRun) -> void:
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)

func defeat(run: DungeonRun) -> bool:
	start_play(run)
	run.battle.seal = false
	run.battle.hp = 0
	run.hero.add_block(100)
	return run.command("end", null, run.revision)

func decode(snapshot: Dictionary, run: DungeonRun) -> Dictionary:
	return Checkpoint.decode(JSON.parse_string(JSON.stringify(snapshot)), run.rules,
		Registry.enemies_by_id, Registry.events_by_id, run.difficulty)

func check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition
