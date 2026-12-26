extends Node

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Decoder := preload("res://game/run/maze/MazeCheckpoint.gd")
const Fallback := preload("res://game/run/maze/MazeFallback.gd")
const Progress := preload("res://game/run/maze/MazeProgress.gd")
const Validator := preload("res://game/run/maze/MazeValidator.gd")
const Phase := DungeonRun.Phase

var checks := 0
var failures := 0

func _ready() -> void:
	var run := DungeonRun.new(true, "maze")
	check(run.start(-9223372036854775807, "hardcore"), "Maze очікує команду руху з входу")
	if run.maze == null:
		get_tree().quit(1)
		return
	var plan := run.get_visible_map()
	var frontier := run.maze.links[run.maze.current_id][0] as String
	check(run.phase == Phase.EXPLORATION and run.battle == null and plan.nodes.size() == 2 and plan.edges.size() == 1,
		"Лише вхід і реальний сусід, розвідка без бою")
	check(plan.nodes.any(func(node: Dictionary) -> bool: return node.id == frontier and node.accessible and not node.has("kind")),
		"Проєкція не розкриває прихований тип")
	var start_checkpoint := round_trip(run, "початковий стан")
	check(start_checkpoint.get("progress") != null and start_checkpoint.progress.run_seed == -9223372036854775807,
		"Від’ємний 64-бітний seed")
	var corrupt := run.encode_maze_checkpoint()
	corrupt.edges.append(corrupt.edges[0])
	check(Decoder.decode(corrupt, run.rules, Registry.enemies_by_id, Registry.events_by_id, run.difficulty).error == "edge",
		"Пошкоджений граф відхилено")
	var compatible := run.encode_maze_checkpoint()
	compatible.generator_version = 2
	compatible.config.generator_version = 2
	var restored := Decoder.decode(compatible, run.rules, Registry.enemies_by_id, Registry.events_by_id, run.difficulty)
	check(restored.error == "" and restored.progress.visible_map(true) == plan, "Сумісна схема не регенерує карту")
	var rng_before := run.rng.state
	var content_before := run.maze.pool.rng.state
	run.get_visible_map()
	check(not run.command("move", run.maze.level.boss_id, run.revision) and run.rng.state == rng_before
		and run.maze.pool.rng.state == content_before and run.maze.steps == 0, "Невалідний рух і перегляд зберігають RNG")

	install_fixture(run)
	verify_regular_battle(run)
	verify_corridor(run)
	verify_finale(run)
	verify_invalid_start()
	print("Дослідження лабіринту · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_regular_battle(run: DungeonRun) -> void:
	var entry := Level.room_id(Vector2i(1, 6))
	var start_revision := run.revision
	var before := run.rng.state
	check(run.command("move", entry, start_revision) and run.phase == Phase.ROOM_REVEAL
		and run.maze.room().roll == 2 and run.rng.state == before, "Вхід використовує pre-rolled d6")
	check(not run.command("move", entry, start_revision) and not run.finish_room_roll(run.roll_id - 1), "Застарілі команди")
	var token := run.roll_id
	check(run.finish_room_roll(token) and not run.finish_room_roll(token) and run.battle != null,
		"Дубль завершального сигналу не створює другий бій")
	var enemy: String = run.battle.enemy.id
	var pool_state := run.maze.pool.rng.state
	start_play(run)
	var hp := run.hero.hp - 2
	run.hero.hp = hp
	run.battle.hp -= 1
	var corruption := run.cards.count("corruption")
	var price := run.escape_price()
	check(run.command("escape", null, run.revision) and run.command("cancel", null, run.revision)
		and run.phase == Phase.PLAY, "Скасування втечі лишає бій")
	check(run.command("escape", null, run.revision), "Підтвердження втечі доступне")
	var previous := run.maze.previous_id
	run.maze.previous_id = run.maze.level.boss_id
	check(not run.command("flee", null, run.revision) and run.cards.count("corruption") == corruption,
		"Некоректний відступ відхилено без списання")
	run.maze.previous_id = previous
	var flee_revision := run.revision
	check(run.command("flee", null, flee_revision) and not run.command("flee", null, flee_revision)
		and run.phase == Phase.EXPLORATION and run.maze.current_id == run.maze.level.entrance_id
		and run.cards.count("corruption") == corruption + price and run.hero.hp == hp,
		"Одна штатна ціна, герой повертається до входу зі своїм HP")
	var restored := round_trip(run, "після втечі")
	check(restored.get("progress") != null and restored.progress.level.rooms[entry].interaction.outcome == "fled",
		"Відновлення відкладеного бою")
	check(run.command("move", entry, run.revision) and run.phase == Phase.ROLL_INTENT and run.battle.enemy.id == enemy
		and run.battle.hp == run.battle.enemy.hp and run.maze.pool.rng.state == pool_state
		and run.maze.interaction().attempt == 2, "Повторний вхід дає свіжий бій з тим самим ворогом")
	defeat_enemy(run)
	var before_reward := run.revision
	check(run.phase == Phase.REWARD and run.maze.room().resolution == Level.Resolution.RESOLVING
		and not run.command("move", previous, run.revision), "Нагорода блокує рух")
	claim(run)
	check(run.phase == Phase.EXPLORATION and run.maze.room().resolution == Level.Resolution.RESOLVED
		and run.maze.interaction().reward_committed and not run.command("reward", "blade", before_reward),
		"Лише завершення нагороди відкриває карту")
	round_trip(run, "після нагороди")
	var cards := run.cards.duplicate()
	check(run.command("move", previous, run.revision) and run.command("move", entry, run.revision)
		and run.phase == Phase.EXPLORATION and run.cards == cards and run.battle == null, "Повернення без повторного бою")

func verify_corridor(run: DungeonRun) -> void:
	var coordinates := [Vector2i(1, 5), Vector2i(2, 5)]
	go(run, coordinates[0])
	defeat_enemy(run)
	claim(run)
	var rng := run.maze.pool.rng
	while true:
		var state := rng.state
		if rng.randi_range(0, run.maze.pool.events.size()) == 0:
			rng.state = state
			break
	go(run, coordinates[1])
	check(run.phase == Phase.EVENT and run.needs_forced_event_confirmation() and run.current_room().id == "corridor",
		"Ризикований Коридор використовує штатне підтвердження")
	var corruption := run.cards.count("corruption")
	var before := run.revision
	check(run.command("confirm_event", null, before) and not run.command("confirm_event", null, before)
		and run.cards.count("corruption") == corruption + 1 and run.maze.interaction().event_committed,
		"Штраф Коридору застосовано один раз")
	var foe: String = run.battle.enemy.id
	start_play(run)
	var price := run.escape_price()
	check(run.command("escape", null, run.revision) and run.command("flee", null, run.revision), "Втеча з бою Коридору")
	round_trip(run, "після втечі з Коридору")
	var corridor_room := Level.room_id(coordinates[1])
	var revealed: Array = run.get_visible_map().nodes.filter(func(entry: Dictionary) -> bool: return entry.id == corridor_room)
	check(revealed.size() == 1 and revealed[0].enemy_id == foe and revealed[0].content_id == "corridor"
		and not revealed[0].resolved, "Карта зберігає зустрінутого в події ворога після втечі")
	go(run, coordinates[1])
	check(run.phase == Phase.ROLL_INTENT and run.battle.enemy.id == foe and run.maze.interaction().attempt == 2
		and run.cards.count("corruption") == corruption + 1 + price, "Повторюється бій, одноразові ефекти збережені")
	defeat_enemy(run)
	claim(run)

func verify_finale(run: DungeonRun) -> void:
	for cell in [Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(5, 2)]:
		go(run, cell)
		if run.phase == Phase.ROLL_INTENT:
			defeat_enemy(run)
			claim(run)
		elif run.phase == Phase.EVENT and run.current_room().id == "dim_stream":
			run.hero.hp = run.hero.hp_max - 8
			var hp := run.hero.hp
			var before := run.cards.count("corruption")
			check(run.command("event", "drink", run.revision) and run.hero.hp == hp + 5
				and run.cards.count("corruption") == before + 1, "Відновлення з чинним лікуванням і Скверною")
			go(run, Vector2i(2, 4))
			go(run, Vector2i(3, 4))
			check(run.phase == Phase.EXPLORATION and run.hero.hp == hp + 5 and run.cards.count("corruption") == before + 1,
				"Повернення до Струмка не повторює ефекти")
		elif run.phase == Phase.EVENT:
			check(run.command("event", Registry.get_event(run.current_room().id).safe, run.revision), "Вихід із події")
	var boss := run.maze.level.boss_id
	check(not run.command("move", boss, run.revision) and run.command("confirm_boss_move", boss, run.revision)
		and run.battle.enemy.id == "enemy_bone_priest" and not run.can_escape(), "Вхід до боса вимагає підтвердження")
	defeat_enemy(run)
	check(run.phase == Phase.WON and run.reward_ids.is_empty() and not run.command("move", boss, run.revision),
		"Перемога над босом завершує maze")

func verify_invalid_start() -> void:
	var rules := Registry.get_dungeon("cursed_dungeon")
	var prior: Variant = rules.maze.room_count_max
	rules.maze.room_count_max = 50
	var maze := DungeonRun.new(true, "maze")
	var linear := DungeonRun.new()
	check(not maze.start(10) and maze.phase == Phase.START and maze.hero == null and linear.start(10),
		"Помилковий профіль maze не блокує linear і не змінює стан")
	rules.maze.room_count_max = prior

func install_fixture(run: DungeonRun) -> void:
	var level := Fallback.build(true)
	var checked := Validator.validate(level, run.rules.maze, true)
	run.maze = Progress.new({"level": level, "links": checked.links, "metrics": checked.metrics, "level_seed": 91,
		"encounter_seed": -9223372036854775807, "attempts": 1, "fallback": true, "rejected": {}}, run.rules, -18, true)
	run.reserve_enemy = run.maze.pool.reserve_enemy
	run.maze.begin()

func go(run: DungeonRun, cell: Vector2i) -> void:
	if not run.command("move", Level.room_id(cell), run.revision):
		check(false, "Перехід до %s" % cell)
		return
	if run.phase == Phase.ROOM_REVEAL:
		run.finish_room_roll(run.roll_id)

func start_play(run: DungeonRun) -> void:
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)

func defeat_enemy(run: DungeonRun) -> void:
	start_play(run)
	run.battle.seal = false
	run.battle.hp = 0
	run.hero.add_block(100)
	check(run.command("end", null, run.revision), "Штатна команда завершення ходу")

func claim(run: DungeonRun) -> void:
	if run.phase != Phase.REWARD:
		return
	var reward := run.reward_ids[0]
	run.command("reward", reward, run.revision)
	if run.phase == Phase.TARGET:
		var targets := RunChoices.candidates(run.cards, run.selection_effects)
		run.command("target", [targets[0]], run.revision)

func round_trip(run: DungeonRun, reason: String) -> Dictionary:
	var snapshot := run.encode_maze_checkpoint()
	var json: Variant = JSON.parse_string(JSON.stringify(snapshot))
	var loaded := Decoder.decode(json, run.rules, Registry.enemies_by_id, Registry.events_by_id, run.difficulty)
	check(loaded.error == "", "Round-trip · %s · %s" % [reason, loaded.error])
	if loaded.error == "":
		var rng := RandomNumberGenerator.new()
		rng.seed = loaded.rng_seed
		rng.state = loaded.rng_state
		var encoded := Decoder.encode(loaded.progress, rng, run.rules.dungeon_id, run.difficulty)
		check(JSON.stringify(encoded) == JSON.stringify(snapshot), "Повний стан збігається · " + reason)
	json.schema_version = "500"
	check(Decoder.decode(json, run.rules, Registry.enemies_by_id, Registry.events_by_id, run.difficulty).error == "schema_version",
		"Несумісна версія відхилена · " + reason)
	json.schema_version = Decoder.VERSION
	json.run_rng.seed = "9223372036854775808"
	check(Decoder.decode(json, run.rules, Registry.enemies_by_id, Registry.events_by_id, run.difficulty).error == "rng",
		"Переповнений seed відхилено · " + reason)
	return loaded

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
