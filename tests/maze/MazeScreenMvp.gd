extends Node

const Screen := preload("res://game/RunScreen.tscn")
const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Phase := DungeonRun.Phase
const Level := preload("res://game/run/maze/MazeLevel.gd")
const MAX_FRAME_WAIT := 4
const FULL_MAP_SEED := 13

var checks := 0
var failures := 0
var captures := ""

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		captures = args[0]
		DirAccess.make_dir_recursive_absolute(captures)
	for locale in ["uk", "en"]:
		var viewport_size := Vector2i(1280, 720) if locale == "uk" else Vector2i(1920, 1080)
		await verify_map(locale, viewport_size)
	await verify_shell()
	print("Інтерфейс лабіринту · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_map(locale: String, viewport_size: Vector2i) -> void:
	Localization.apply_locale(locale)
	var screen := Screen.instantiate() as RunScreen
	screen.run = DungeonRun.new(true, "maze")
	if DisplayServer.get_name() != "headless":
		get_tree().root.size = viewport_size
	add_child(screen)
	if not screen.start_new_run("hardcore", FULL_MAP_SEED):
		check(false, "Старт сцени · " + locale)
		screen.queue_free()
		return
	for frame in MAX_FRAME_WAIT:
		await get_tree().process_frame
	var map = screen.maze_map
	var run := screen.run
	var canvas_rect: Rect2 = map.canvas.get_global_rect()
	var panel_rect: Rect2 = map.panel.get_global_rect()
	check(map.visible and map.panel.visible and not map.open_button.visible and map.buttons.size() == 2,
		"Повна панель на старті й тільки видимі кімнати · " + locale)
	check(panel_rect.encloses(canvas_rect) and not panel_rect.intersects(screen.hud.hero_vitals.get_global_rect())
		and not panel_rect.intersects(screen.hud.pause_slot.get_global_rect())
		and not panel_rect.intersects(screen.hud.get_node("Oath").get_global_rect()), "Карта не перекриває HUD · " + locale)
	var entrance_marker: Button = map.buttons[run.maze.level.entrance_id]
	check(not entrance_marker.get_node("Nervat").visible and entrance_marker.text == "⌂",
		"Розвіданий вхід зберігає власну позначку · " + locale)
	check(map.heading.text == ("Забуті катакомби" if locale == "uk" else "Forgotten Catacombs")
		and map.detail.text == Localization.text("maze.first_hint"), "Локалізація карти · " + locale)
	await capture("entry-" + locale)
	await click(map.close_button)
	check(not map.panel.visible and map.open_button.has_focus(), "Доступ до карти з HUD · " + locale)
	await click(map.open_button)
	var revision := run.revision
	var actual_frontier := run.maze.links[run.maze.current_id][0] as String
	var marker: Button = map.buttons[actual_frontier]
	var sign: TextureRect = marker.get_node("Nervat")
	check(marker.has_focus() and canvas_rect.encloses(marker.get_global_rect())
		and sign.visible and sign.texture == preload("res://game/assets/art/catacombs/nervat_fallen_monochrome_64.png")
		and not marker.get_node("Portrait").visible
		and not marker.get_node("Completed").visible
		and marker.tooltip_text.contains(Localization.text("maze.room.unknown")),
		"Фокус і знак Нервата для нерозвіданої кімнати · " + locale)
	press_accept(locale == "en")
	await get_tree().process_frame
	check(not map.visible and run.phase == Phase.ROOM_REVEAL and run.revision > revision,
		"Прийняття кімнати через системний ввід · " + locale)
	var roll: int = run.roll_id
	var board := screen.get_node("Board")
	screen._on_landed(roll)
	check(not map.visible and run.phase in [Phase.ROLL_INTENT, Phase.EVENT] and roll <= run.roll_id and board.active_token != roll,
		"Кімнатний d6 завершує власний етап · " + locale)

	if screen.enemy_intro.visible:
		screen.enemy_intro.continue_button.pressed.emit()
	board.cancel_roll()
	var resolved := run.maze.links[run.maze.level.boss_id][0] as String
	run.maze.current_id = resolved
	var examples := populate_gallery(run)
	run.begin_exploration()
	run.revision += 1
	screen.refresh()
	for frame in MAX_FRAME_WAIT:
		await get_tree().process_frame
	check(not screen.enemy_intro.visible and map.buttons.size() == int(run.maze.config.room_count_max) and map.buttons.values().all(
		func(button: Button) -> bool: return map.canvas.get_global_rect().encloses(button.get_global_rect())),
		"Уся карта вміщується за максимального наповнення · " + locale)
	check_illustrations(screen, examples, locale)
	await capture("full-" + locale)
	var boss_marker: Button = map.buttons[run.maze.level.boss_id]
	check(boss_marker.get_node("Nervat").visible and not boss_marker.get_node("Portrait").visible,
		"Навіть біля боса вміст приховано до першого входу · " + locale)
	boss_marker.pressed.emit()
	check(map.confirm_button.visible and map.confirm_button.has_focus() and run.phase == Phase.EXPLORATION,
		"Попередження про боса і фокус підтвердження · " + locale)
	await capture("boss-" + locale)
	check(screen.cancel_map_confirmation() and boss_marker.has_focus() and not map.confirm_button.visible
		and run.phase == Phase.EXPLORATION, "Скасування повертає фокус · " + locale)
	screen.prepare_for_pause()
	get_tree().paused = true
	boss_marker.pressed.emit()
	map.confirm_button.pressed.emit()
	check(run.phase == Phase.EXPLORATION, "Пауза блокує команду руху · " + locale)
	get_tree().paused = false
	screen.prepare_to_resume(false)
	screen.stop_audio()
	screen.queue_free()
	await get_tree().create_timer(0.12).timeout

func populate_gallery(run: DungeonRun) -> Dictionary:
	var examples := {}
	var enemy_index := 0
	var event_index := 0
	for id in run.maze.level.sorted_ids():
		var room: Dictionary = run.maze.level.rooms[id]
		room.visibility = Level.Visibility.VISITED
		room.resolution = Level.Resolution.RESOLVED
		match room.kind:
			Level.ENEMY:
				var enemy: String = run.rules.enemies[enemy_index % run.rules.enemies.size()]
				room.interaction = {"enemy_id": enemy, "attempt": 1}
				enemy_index += 1
				if not examples.has("fled"):
					room.resolution = Level.Resolution.UNRESOLVED
					examples.fled = id
				elif not examples.has("defeated"):
					examples.defeated = id
			Level.EVENT, Level.RISKY_EVENT:
				var event: String = run.rules.events[event_index % run.rules.events.size()]
				room.interaction = {"event_id": event}
				event_index += 1
				if not examples.has("event"):
					examples.event = id
				elif not examples.has("mixed"):
					room.interaction = {"event_id": "corridor", "enemy_id": "enemy_bone_hound", "attempt": 1}
					examples.mixed = id
			Level.RECOVERY:
				room.interaction = {"event_id": run.maze.config.recovery_event_id}
	var boss: Dictionary = run.maze.level.rooms[run.maze.level.boss_id]
	boss.visibility = Level.Visibility.DISCOVERED
	boss.resolution = Level.Resolution.UNRESOLVED
	return examples

func check_illustrations(screen: RunScreen, examples: Dictionary, locale: String) -> void:
	var markers: Dictionary = screen.maze_map.buttons
	var rooms: Dictionary = screen.run.maze.level.rooms
	var fled: Button = markers[examples.fled]
	var defeated: Button = markers[examples.defeated]
	var event: Button = markers[examples.event]
	var mixed: Button = markers[examples.mixed]
	check([fled, defeated, event, mixed].all(
		func(marker: Button) -> bool: return not marker.get_node("Nervat").visible),
		"Після першого входу знак Нервата зникає · " + locale)
	check(fled.get_node("Portrait").texture == screen.hud.enemy_portrait(rooms[examples.fled].interaction.enemy_id)
		and fled.get_node("Portrait").visible and not fled.get_node("Completed").visible
		and not fled.get_node("Portrait/DefeatedShade").visible, "Після втечі видно того самого ворога без галочки · " + locale)
	check(defeated.get_node("Portrait").texture == screen.hud.enemy_portrait(rooms[examples.defeated].interaction.enemy_id)
		and defeated.get_node("Completed").visible and defeated.get_node("Portrait/DefeatedShade").visible,
		"Переможений ворог позначений галочкою і затемнений · " + locale)
	var event_id: String = rooms[examples.event].interaction.event_id
	var illustration: String = Registry.get_event(event_id).get("art_id", event_id)
	check(event.get_node("Portrait").texture == CatacombArt.texture(illustration)
		and event.get_node("Completed").visible and not event.get_node("Portrait/DefeatedShade").visible,
		"Подія показує власну ілюстрацію та стан завершення · " + locale)
	check(mixed.get_node("Portrait").texture == screen.hud.enemy_portrait("enemy_bone_hound")
		and mixed.get_node("Completed").visible
		and mixed.tooltip_text.contains(ContentText.title("event", "corridor"))
		and mixed.tooltip_text.contains(ContentText.title("enemy", "enemy_bone_hound")),
		"Бій з події показує зустрінутого ворога й зберігає назву події · " + locale)

func verify_shell() -> void:
	var shell := Shell.instantiate()
	add_child(shell)
	var rules := Registry.get_dungeon("cursed_dungeon")
	var original: String = rules.layout_mode
	rules.layout_mode = "maze"
	var character := CharacterCatalog.DEFAULT_ID
	shell.show_intro(character)
	check(shell.intro != null and shell.battle == null, "Вступ перед встановленням забігу")
	shell.complete_intro(character)
	var current: RunScreen = shell.battle
	check(current != null and current.run.phase == Phase.EXPLORATION and current.maze_map.visible,
		"Штатна оболонка встановлює maze й відкриває карту")
	if current != null:
		var seed_value: int = current.run.maze.run_seed
		var room_count: Variant = rules.maze.room_count_max
		rules.maze.room_count_max = 50
		shell.open_pause()
		shell.do_pause_transition(&"restart")
		shell.complete_intro(character)
		check(shell.battle == current and current.run.maze.run_seed == seed_value and shell.pause_menu.visible,
			"Невдала генерація під час перезапуску зберігає чинний забіг")
		rules.maze.room_count_max = room_count
		shell.remove_battle()
		shell.close_pause_layer()
	rules.layout_mode = original
	shell.queue_free()
	await get_tree().create_timer(0.8).timeout

func click(button: Button) -> void:
	for down in [true, false]:
		var pointer := InputEventMouseButton.new()
		pointer.position = button.get_global_rect().get_center()
		pointer.button_index = MOUSE_BUTTON_LEFT
		pointer.pressed = down
		get_viewport().push_input(pointer, true)
	await get_tree().process_frame

func press_accept(joypad: bool) -> void:
	var input: InputEvent
	if joypad:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_A
		input = button
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		input = key
	input.pressed = true
	Input.parse_input_event(input)
	var release := input.duplicate()
	release.pressed = false
	Input.parse_input_event(release)

func capture(name: String) -> void:
	if captures.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var output := get_viewport().get_texture().get_image()
	check(output.save_png(captures.path_join(name + ".png")) == OK, "Збереження кадру " + name)

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
