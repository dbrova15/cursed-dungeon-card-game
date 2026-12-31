extends Node

const Screen := preload("res://game/RunScreen.tscn")
const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Phase := DungeonRun.Phase
const Level := preload("res://game/run/maze/MazeLevel.gd")
const Revisit := preload("res://game/run/maze/MazeRevisit.gd")
const BoardView := preload("res://game/board/Board.gd")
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
	verify_side_slots(screen, locale)
	var canvas_rect: Rect2 = map.graph.get_global_rect()
	var board := screen.get_node("Board") as BoardView
	check(map.is_visible_in_tree() and not screen.hud.is_visible_in_tree() and not board.is_visible_in_tree()
		and not board.get_node("Distance").visible and not screen.hud.get_node("HearthBackdrop").visible
		and not screen.room_reveal.visible and map.buttons.size() == 2,
		"Під час дослідження активна лише повноекранна мапа · " + locale)
	check(map.get_global_rect().encloses(canvas_rect) and not canvas_rect.intersects(map.room_art.get_global_rect())
		and not canvas_rect.intersects(map.get_node("%HeroPortrait").get_global_rect())
		and screen.get_pause_slot() == map.pause_slot, "Карта, бічні панелі й меню мають окремі місця · " + locale)
	var entrance_marker: Button = map.buttons[run.maze.level.entrance_id]
	check(get_viewport().gui_get_focus_owner() == null and map.selected_id.is_empty(),
		"Карта відкривається без фокусу й вибраного маркера · " + locale)
	var gate := map.room_art.texture as AtlasTexture
	check(map.room_title.text == Localization.text("maze.room.entrance")
		and gate != null and gate.atlas == preload("res://game/assets/art/catacombs/overgrown/hall.webp")
		and Rect2(Vector2.ZERO, gate.atlas.get_size()).encloses(gate.region)
		and map.confirm_button.disabled, "На вході видно ілюстрацію, перехід у поточну кімнату недоступний · " + locale)
	check(not entrance_marker.get_node("Nervat").visible and entrance_marker.text == "⌂",
		"Розвіданий вхід зберігає власну позначку · " + locale)
	check(map.heading.text == Localization.text("maze.title") and map.progress.text.contains("1/")
		and map.get_node("%HeroHP").text.contains(str(run.hero.hp)), "Назва й стан героя беруться з забігу · " + locale)
	check(not map.get_node("%LegendFirst").text.contains("━"),
		"У легенді немає позначки смужки доступного переходу · " + locale)
	var current_sign: Control = entrance_marker.get_node("CurrentPosition")
	var legend_sign: Control = map.get_node("%LegendPosition")
	check(current_sign.visible and current_sign.scene_file_path == legend_sign.scene_file_path
		and current_sign.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"Поточна кімната й легенда використовують той самий жетон · " + locale)
	var sign_rect := current_sign.get_global_rect()
	var entrance_rect := entrance_marker.get_global_rect()
	check(canvas_rect.encloses(sign_rect) and entrance_rect.encloses(sign_rect)
		and sign_rect.position.x > entrance_rect.get_center().x and sign_rect.end.y < entrance_rect.get_center().y,
		"Жетон повністю вміщується в правій верхній чверті кімнати · " + locale)
	await capture("entry-" + locale)
	var revision := run.revision
	await click(entrance_marker)
	await click(entrance_marker, true)
	check(run.revision == revision and run.phase == Phase.EXPLORATION and map.confirm_button.disabled,
		"Подвійний клік по поточній кімнаті не переміщує героя · " + locale)
	var actual_frontier := run.maze.links[run.maze.current_id][0] as String
	var marker: Button = map.buttons[actual_frontier]
	var sign: TextureRect = marker.get_node("Nervat")
	await click(marker)
	check(run.revision == revision and run.phase == Phase.EXPLORATION and map.selected_id == actual_frontier,
		"Клік обирає кімнату без переміщення · " + locale)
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
	check(screen.room_reveal.is_visible_in_tree() and not screen.hud.is_visible_in_tree()
		and not board.is_visible_in_tree() and screen.get_pause_slot() == screen.reveal_pause_slot
		and screen.room_reveal.board.camera.fov < board.camera.fov,
		"Екран відкриття показує арену для кидка без бойового HUD · " + locale)
	var roll: int = run.roll_id
	screen._on_landed(roll)
	check(run.phase == Phase.ROOM_REVEAL and screen.room_reveal.board.active_token == roll,
		"Бойовий сигнал не завершує кімнатний кидок · " + locale)
	await verify_dice_transfer(screen, run.maze.reveal_face(), "room-" + locale)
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
	check(not screen.enemy_intro.visible and map.buttons.size() == int(run.maze.config.room_count_max)
		and map.graph.clip_contents, "Велика карта містить усі відомі кімнати в області огляду · " + locale)
	await get_tree().create_timer(map.graph.reveal_seconds + 0.04).timeout
	await capture("full-" + locale)
	var version_before_zoom := run.revision
	var old_zoom: float = map.graph.zoom
	var zoom_in: Button = map.get_node("%ZoomIn")
	var zoom_out: Button = map.get_node("%ZoomOut")
	var center: Button = map.get_node("%CenterMap")
	check(zoom_in.get_node("Lens").increase and not zoom_out.get_node("Lens").increase
		and zoom_in.text.is_empty() and zoom_out.text.is_empty()
		and not zoom_in.accessibility_name.is_empty() and not zoom_out.accessibility_name.is_empty(),
		"Кнопки масштабу мають лупи та доступні назви · " + locale)
	check(center.text == ("До поточної позиції" if locale == "uk" else "Center on Current Position")
		and not center.tooltip_text.is_empty(), "Назва й підказка описують центрування · " + locale)
	await click(zoom_in)
	check(map.graph.zoom > old_zoom and run.revision == version_before_zoom,
		"Масштаб не змінює стан забігу · " + locale)
	await click(zoom_out)
	check(is_equal_approx(map.graph.zoom, old_zoom), "Лупа з мінусом повертає масштаб · " + locale)
	var before_pan: Vector2 = map.graph.pan
	map.graph.pan_by(Vector2(72, 0))
	if map.graph.pan.is_equal_approx(before_pan):
		map.graph.pan_by(Vector2(-72, 0))
	check(not map.graph.pan.is_equal_approx(before_pan) and run.revision == version_before_zoom,
		"Переміщення огляду не змінює стан забігу · " + locale)
	map.center_map()
	check_illustrations(screen, examples, locale)
	var altar: Button = map.buttons[examples.altar]
	var question: Label = altar.get_node("Revisit")
	var completed: Label = altar.get_node("Completed")
	check(question.visible and completed.visible and altar.get_node("Portrait").visible
		and altar.get_global_rect().encloses(question.get_global_rect())
		and not question.get_global_rect().intersects(completed.get_global_rect())
		and altar.tooltip_text.contains(Localization.text("maze.revisit_due")),
		"Позначка зміни обстановки поруч із портретом і галочкою · " + locale)
	var boss_marker: Button = map.buttons[run.maze.level.boss_id]
	check(boss_marker.text == "✦" and not boss_marker.get_node("Portrait").visible,
		"Навіть біля боса вміст приховано до першого входу · " + locale)
	map.graph.reveal_marker(run.maze.level.boss_id)
	await click(boss_marker)
	await click(boss_marker, true)
	check(not map.boss_confirmation.is_empty() and get_viewport().gui_get_focus_owner() == null
		and run.phase == Phase.EXPLORATION, "Подвійний клік відкриває попередження без початкового фокусу · " + locale)
	var boss_revision := run.revision
	await click(boss_marker, true)
	check(not map.boss_confirmation.is_empty() and run.revision == boss_revision,
		"Клік по кімнаті не обходить відкрите попередження про боса · " + locale)
	await capture("boss-" + locale)
	check(screen.cancel_map_confirmation() and get_viewport().gui_get_focus_owner() == null
		and map.boss_confirmation.is_empty() and run.phase == Phase.EXPLORATION,
		"Скасування лишає фокус вільним · " + locale)
	screen.prepare_for_pause()
	get_tree().paused = true
	boss_marker.pressed.emit()
	map.confirm_button.pressed.emit()
	check(run.phase == Phase.EXPLORATION, "Пауза блокує команду руху · " + locale)
	get_tree().paused = false
	screen.prepare_to_resume(false)
	await verify_revisit_feedback(screen, examples.altar, locale)
	await verify_replaced_roll(screen, locale)
	screen.stop_audio()
	screen.queue_free()
	await get_tree().create_timer(0.12).timeout

func verify_side_slots(screen: RunScreen, locale: String) -> void:
	var hud = screen.hud
	var discard: Rect2 = hud.get_node("DiscardStone").get_global_rect()
	var draw: Rect2 = hud.get_node("DrawStone").get_global_rect()
	var die_target: Vector2 = hud.maze_side_slots.die_result.global_position
	check(discard.end.y < draw.position.y and draw.end.y < die_target.y,
		"Скид, колода й кубик розділені в бойовому HUD · " + locale)
	check(draw.encloses(hud.deck_motion.draw_top.get_global_rect())
		and discard.encloses(hud.deck_motion.discard_top.get_global_rect())
		and hud.arena.discard_target == hud.deck_motion.discard_top,
		"Добір і скид використовують перенесені цілі · " + locale)
	check(not screen.get_node("Board").die.visible, "Слот результату порожній до першого кидка · " + locale)

func verify_dice_transfer(screen: RunScreen, face: int, label: String) -> void:
	var room_roll := screen.run.phase == Phase.ROOM_REVEAL
	var reveal := screen.room_reveal
	var board := (reveal.board if room_roll else screen.get_node("Board")) as BoardView
	var target := (reveal.result_marker if room_roll else screen.hud.maze_side_slots.die_result) as Marker2D
	var token := screen.run.roll_id
	var landed_tokens: Array[int] = []
	var record := func(landed_token: int) -> void: landed_tokens.append(landed_token)
	board.landed.connect(record)
	for tick in ceili(board.max_roll_seconds * Engine.physics_ticks_per_second) + 8:
		if board.die.freeze or board.active_token != token:
			break
		await get_tree().physics_frame
	check(board.die.freeze and board.active_token == token and landed_tokens.is_empty(),
		"Після фізики результат очікує завершення переносу · " + label)
	var initial_pose := board.die.global_transform
	await get_tree().create_timer(board.result_travel_seconds * 0.42).timeout
	check(board.active_token == token and not initial_pose.is_equal_approx(board.die.global_transform),
		"Кубик проходить проміжну позицію · " + label)
	await capture("dice-in-flight-" + label)
	var before_pause := board.die.global_transform
	screen.prepare_for_pause()
	get_tree().paused = true
	await get_tree().create_timer(0.12).timeout
	check(before_pause.is_equal_approx(board.die.global_transform) and landed_tokens.is_empty(),
		"Пауза зупиняє перенос без завершення кидка · " + label)
	get_tree().paused = false
	screen.prepare_to_resume(false)
	for tick in ceili(board.result_travel_seconds * Engine.physics_ticks_per_second) + 8:
		if board.active_token != token:
			break
		await get_tree().physics_frame
	board.landed.disconnect(record)
	check(landed_tokens == [token], "Завершення переносу оголошує результат один раз · " + label)
	verify_dice_pose(board, target, face, label)
	if room_roll:
		var viewport_center := board.get_viewport().get_visible_rect().size.x * 0.5
		var actual := board.camera.unproject_position(board.die.global_position)
		var start_depth := -board.camera.to_local(board.start.global_position).z
		check(absf(actual.x - viewport_center) < 0.5 and -board.camera.to_local(board.die.global_position).z < start_depth
			and reveal.visible and screen.run.phase == Phase.ROOM_REVEAL and not reveal.result_hold.is_stopped(),
			"Кімнатний кубик підлітає до центру й лишає грань видимою · " + label)
	await capture("dice-in-slot-" + label)
	if room_roll:
		await reveal.landed

func verify_dice_pose(board: BoardView, target: Marker2D, face: int, label: String) -> void:
	var screen_center := target.get_global_transform_with_canvas().origin
	check(board.die.visible and not board.result.visible
		and board.camera.unproject_position(board.die.global_position).distance_to(screen_center) < 0.5
		and board.die.face_normal(face).dot(board.camera.global_basis.z) > 0.75,
		"Справжня грань спрямована до камери у своєму слоті · " + label)

func verify_replaced_roll(screen: RunScreen, locale: String) -> void:
	var board := screen.get_node("Board") as BoardView
	var first_token := screen.run.roll_id + 1
	var landed_tokens: Array[int] = []
	var record := func(token: int) -> void: landed_tokens.append(token)
	board.landed.connect(record)
	var normal_limit := board.max_roll_seconds
	board.max_roll_seconds = 0.5
	board.roll(6, first_token)
	for tick in ceili(board.max_roll_seconds * Engine.physics_ticks_per_second) + 8:
		if board.die.freeze:
			break
		await get_tree().physics_frame
	check(board.active_token == first_token and board.die.freeze,
		"Кидок за лімітом також починає перенос · " + locale)
	board.max_roll_seconds = normal_limit
	board.roll(1, first_token + 1)
	await get_tree().create_timer(board.result_travel_seconds + 0.1).timeout
	check(board.active_token == first_token + 1 and landed_tokens.is_empty(),
		"Новий кидок замінює незавершений перенос · " + locale)
	board.cancel_roll()
	await get_tree().create_timer(board.result_travel_seconds).timeout
	check(not board.die.visible and landed_tokens.is_empty(),
		"Скасований кидок не повертає кубик у слот · " + locale)
	board.landed.disconnect(record)

func verify_revisit_feedback(screen: RunScreen, target: String, locale: String) -> void:
	var run := screen.run
	var room: Dictionary = run.maze.level.rooms[target]
	var neighbor: String = run.maze.links[target][0]
	run.maze.level.rooms[neighbor].resolution = Level.Resolution.RESOLVED
	var intro = screen.enemy_intro
	var board := screen.get_node("Board")
	for rolled in [2, 6, 4, 5]:
		board.cancel_roll()
		run.maze.current_id = neighbor
		room.revisit = {}
		room.last_visit_resolved = run.maze.resolved_count - Revisit.ROOMS_BEFORE_CHECK
		for seed_value in 1024:
			if Revisit.generate(seed_value, target, "", run.maze.pool.enemies, {}).face == rolled:
				run.maze.level_seed = seed_value
				break
		run.begin_exploration()
		run.revision += 1
		screen.refresh()
		if rolled == 2:
			var marker: Button = screen.maze_map.buttons[target]
			screen.maze_map.graph.reveal_marker(target)
			var steps := run.maze.steps
			await click(marker)
			await click(marker, true)
			check(run.maze.current_id == target and run.maze.steps == steps + 1,
				"Подвійний клік один раз запускає перехід до сусідньої кімнати · " + locale)
		else:
			screen._on_action("move", target, run.revision)
		check(run.phase == Phase.ROOM_REVEAL and run.maze.reveal_face() == rolled
			and screen.room_reveal.get_node("%Title").text == "maze.revisit_checking",
			"Під час кидка видно його призначення · %s · %d" % [locale, rolled])
		var token := run.roll_id
		screen._on_room_landed(token)
		await get_tree().process_frame
		verify_dice_pose(screen.room_reveal.board, screen.room_reveal.result_marker, rolled, "%s · %d" % [locale, rolled])
		match rolled:
			2:
				var expected := "Ти вже був у цій кімнаті. За час твоєї відсутності тут нічого не сталося." if locale == "uk" \
					else "You've been in this room before. Nothing happened while you were away."
				var illustration := preload("res://game/assets/art/catacombs/overgrown/empty_dungeon_room.webp")
				check(intro.visible and intro.get_node("%Introduction").text == expected
					and intro.get_node("%EnemyName").text == ("Порожня кімната підземелля" if locale == "uk" else "Empty Dungeon Room")
					and intro.continue_button.text == Localization.text("maze.revisit_back_to_map")
					and intro.continue_button.has_focus() and not screen.maze_map.visible,
					"Попап пояснює результат без змін і тримає фокус · " + locale)
				check(intro.room_result_illustration == illustration and intro.get_node("%Portrait").visible
					and intro.get_node("%Portrait").texture == illustration,
					"Попап відразу показує погоджену ілюстрацію зі сцени · " + locale)
				await capture("revisit-unchanged-" + locale)
				screen.prepare_for_pause()
				get_tree().paused = true
				intro.continue_button.pressed.emit()
				check(intro.visible and run.phase == Phase.ROOM_REVEAL, "Пауза зберігає результат · " + locale)
				get_tree().paused = false
				screen.prepare_to_resume(false)
				screen.restore_focus_after_pause(intro.continue_button)
				await click(intro.continue_button)
				var revision := run.revision
				screen._on_room_landed(token)
				check(not intro.visible and screen.maze_map.visible and run.phase == Phase.EXPLORATION
					and revision == run.revision, "Підтвердження повертає мапу один раз · " + locale)
				var map = screen.maze_map
				check(map.visible and map.room_art.texture == CatacombArt.texture("bone_altar")
					and map.room_title.text == ContentText.title("event", "bone_altar"),
					"Повторний кидок не замінює ілюстрацію Вівтаря · " + locale)
			6:
				var notice := "За час твоєї відсутності тут сталася нова подія." if locale == "uk" \
					else "Something happened here while you were away."
				var description := ContentText.field("event", "bone_altar_offering", "description")
				var popup = screen.hud.decision_popup
				check(run.phase == Phase.EVENT and popup.visible
					and popup.event_description.text == notice + "\n\n" + description,
					"Попап події одразу показує сюжет · " + locale)
				await capture("revisit-event-" + locale)
			4, 5:
				var notice := "Поки тебе тут не було, до кімнати зайшов ворог." if locale == "uk" \
					else "An enemy entered the room while you were away."
				check(run.phase == Phase.ROLL_INTENT and intro.visible and not intro.auto_dismiss
					and intro.panel.custom_minimum_size == intro.intro_minimum_size
					and intro.get_node("%Introduction").text == notice + "\n\n" + ContentText.field("enemy", run.battle.enemy.id, "intro")
					and intro.get_node("%Portrait").visible
					and intro.get_node("%Portrait").texture == screen.hud.enemy_portrait(run.battle.enemy.id)
					and intro.get_node("%EnemyName").text == ContentText.title("enemy", run.battle.enemy.id),
					"Попап одразу представляє ворога й показує портрет · %s · %d" % [locale, rolled])
				await capture("revisit-enemy-%d-%s" % [rolled, locale])
				await click(intro.continue_button)
				if rolled == 5:
					await verify_dice_transfer(screen, run.face, "battle-" + locale)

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
				elif not examples.has("altar"):
					room.interaction = {"event_id": "bone_altar"}
					room.last_visit_resolved = 2
					run.maze.resolved_count = 5
					examples.altar = id
			Level.RECOVERY:
				room.interaction = {"event_id": run.maze.config.recovery_event_id}
				examples.recovery = id
	var boss: Dictionary = run.maze.level.rooms[run.maze.level.boss_id]
	boss.visibility = Level.Visibility.DISCOVERED
	boss.resolution = Level.Resolution.UNRESOLVED
	run.maze.visited_count = run.maze.level.rooms.size() - 1
	return examples

func check_illustrations(screen: RunScreen, examples: Dictionary, locale: String) -> void:
	var markers: Dictionary = screen.maze_map.buttons
	var rooms: Dictionary = screen.run.maze.level.rooms
	var fled: Button = markers[examples.fled]
	var defeated: Button = markers[examples.defeated]
	var event: Button = markers[examples.event]
	var mixed: Button = markers[examples.mixed]
	var recovery_badge: Label = markers[examples.recovery].get_node("TypeBadge")
	check(recovery_badge.visible and recovery_badge.text == "+",
		"Відома кімната відновлення зберігає знак із легенди поверх ілюстрації · " + locale)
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
		check(shell.pause_access.slot == current.maze_map.pause_slot,
			"Пауза використовує слот активної сцени карти")
		var map = current.maze_map
		var revision := current.run.revision
		var tab := InputEventKey.new()
		tab.keycode = KEY_TAB
		press(tab)
		await get_tree().process_frame
		var chosen := get_viewport().gui_get_focus_owner()
		check(map.graph.has_marker_focus() and map.buttons.get(map.selected_id) == chosen
			and current.run.revision == revision, "Tab дозволяє самостійно вибрати кімнату")
		shell.open_pause()
		shell.resume_run()
		check(chosen != null and chosen.has_focus(), "Пауза зберігає елемент, обраний клавіатурою")
		get_viewport().gui_release_focus()
		shell.open_pause()
		shell.resume_run()
		check(get_viewport().gui_get_focus_owner() == null, "Пауза без фокусу не відновлює стару ціль")
		var direction := InputEventJoypadButton.new()
		direction.button_index = JOY_BUTTON_DPAD_RIGHT
		press(direction)
		await get_tree().process_frame
		check(map.graph.has_marker_focus() and current.run.revision == revision,
			"Команда геймпада встановлює фокус без переходу між кімнатами")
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

func click(button: Button, double_press := false) -> void:
	for down in [true, false]:
		var pointer := InputEventMouseButton.new()
		pointer.position = button.get_global_rect().get_center()
		pointer.button_index = MOUSE_BUTTON_LEFT
		pointer.pressed = down
		pointer.double_click = down and double_press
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
	press(input)

func press(input: InputEvent) -> void:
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
