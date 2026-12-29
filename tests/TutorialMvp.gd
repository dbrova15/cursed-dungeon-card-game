extends Node

const SHELL := preload("res://game/bootstrap/GameShell.tscn")
const Routes := preload("res://tests/maze/TutorialMazeRoutes.gd")
const BoardView := preload("res://game/board/Board.gd")
const Phase := DungeonRun.Phase
const GUARD := "r_1_0"
const STREAM := "r_2_0"
const ENTRANCE := "r_0_0"
const TEMPLE := "r_2_1"
const WHISPER := "r_1_1"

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
	Routes.new(check).verify()
	await verify_ui()
	print("Навчання · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_ui() -> void:
	var initial_locale := TranslationServer.get_locale()
	Localization.apply_locale("uk")
	var shell := SHELL.instantiate()
	add_child(shell)
	var menu: Button = shell.menu.get_node("%Tutorial")
	check(menu.visible and menu.text == "Навчання", "Навчання доступне з меню")
	menu.pressed.emit()
	var screen: RunScreen = shell.battle
	if not check(screen != null and screen.run is TutorialRun, "Кнопка запускає навчання"):
		shell.queue_free()
		return
	var hud = screen.hud
	var guide: TutorialHintPanel = hud.tutorial_message
	var intro_tip: Label = screen.enemy_intro.get_node("%TutorialHint")
	var intro: Label = screen.enemy_intro.get_node("%Introduction")
	var map = screen.maze_map
	check(map.visible and not hud.is_visible_in_tree() and map.heading.text.begins_with("Навчальний лабіринт") and map.progress.text.contains("0/3")
		and get_viewport().gui_get_focus_owner() == null and map.selected_id.is_empty() and not screen.run.record_history,
		"Навчання відкриває карту й підказку без початкового фокусу")
	await capture_localized(screen, "entry")
	if not await verify_dice_lesson(screen):
		return
	check(screen.enemy_intro.visible and not guide.visible
		and intro_tip.is_visible_in_tree() and intro_tip.text.begins_with("Підказка:")
		and intro_tip.get_theme_color("font_color") != intro.get_theme_color("font_color"),
		"Представлення ворога має окрему підказку з кольоровим підписом")
	await land(screen)
	var spotlight = hud.tutorial_spotlight
	check(not map.visible and hud.get_node("EnemyArchivolt").is_visible_in_tree() and hud.get_node("Portrait").visible
		and hud.get_node("EnemyHP").visible and hud.enemy_name.text == ContentText.title("enemy", "enemy_rotting_guard"),
		"У бою замість кімнати видно портрет, арку, ім’я й HP Сторожа")
	check(guide.visible and guide.info.text.contains("Сторожа") and hud.mulligan_confirm.visible
		and not hud.message_stone.visible, "Підказка стартової руки використовує навчальний шар")
	check(spotlight.visible and hud.hand in spotlight.targets and hud.intent_card in spotlight.targets
		and hud.mulligan_action in spotlight.targets, "Стартова підказка виділяє руку, намір і підтвердження")
	click_at(hud.mulligan_confirm.get_global_rect().get_center())
	await wait_until(func() -> bool: return not screen.resolving)
	check(screen.run.phase == Phase.PLAY and spotlight.visible
		and guide.info.text.contains("підсвічену") and hud.hand.get_child(0) in spotlight.targets,
		"Перший клік залишає руку й відкриває підсвічений Захист")
	var dismiss_key := InputEventKey.new()
	dismiss_key.keycode = KEY_F7
	dismiss_key.pressed = true
	get_viewport().push_input(dismiss_key, true)
	screen.refresh()
	check(not spotlight.visible and guide.info.text.contains("підсвічену"),
		"Клавіша прибирає затемнення, повторний рендер тієї самої підказки його не поновлює")
	shell.open_pause()
	Localization.apply_locale("en")
	shell.resume_run()
	await get_tree().process_frame
	check(guide.info.text.contains("highlighted card"), "Підказка змінює мову під час навчання")
	click_at(hud.hand.get_child(0).get_global_rect().get_center())
	check(spotlight.visible and hud.turn_forecast in spotlight.targets
		and hud.hand.get_child(0) in spotlight.targets, "Після Захисту підсвічено атаку й прогноз")
	await verify_step_preview(screen)
	hud.hand.get_child(screen.run.battle.deck.hand.find("strike")).pressed.emit()
	check(spotlight.visible and hud.turn_forecast in spotlight.targets
		and hud.battle_actions.end_turn_button in spotlight.targets
		and hud.hand.get_child(0) in spotlight.targets and guide.info.text.contains("third card"),
		"Підказка пояснює третю карту й виділяє її варіанти, прогноз і Кінець ходу")
	click_at(hud.battle_actions.end_turn_button.get_global_rect().get_center())
	check(not spotlight.visible and screen.resolving, "Клік по Кінцю ходу одразу запускає обмін")
	await verify_guard_contact(shell, screen)
	check(await wait_until(func() -> bool: return not screen.resolving), "Перший обмін закінчується")
	check(not hud.tutorial_effects.visible and hud.tutorial_effects.exchange == null,
		"Скид завершує ефекти й відпускає результат обміну")
	await land(screen)
	check(guide.info.text.contains("3 block") and guide.info.text.contains("3 damage")
		and hud.hand.get_child(0).get_node("RewardHighlight").visible,
		"Підказка другого ходу пояснює обидва ефекти Обітниці")
	hud.hand.get_child(0).pressed.emit()
	hud.hand.get_child(0).pressed.emit()
	var bonus: Control = hud.arena.staged[1].get_node("Forecast/Metrics/Empower")
	check(spotlight.visible and bonus.is_visible_in_tree() and bonus in spotlight.targets
		and bonus.get_node("Value").text == "+3" and guide.info.text.contains("gold number"),
		"Після атаки підсвічено справжню позначку +3 в її прогнозі")
	await verify_vow_preview(screen)
	await end_turn(screen)
	await land(screen)
	check(spotlight.visible and spotlight.active_hint == &"tutorial.prepared_block"
		and hud.enemy_statuses in spotlight.targets and hud.hand.get_child(0) in spotlight.targets,
		"На третьому ході підсвічено блок і Випад")
	hud.hand.get_child(screen.run.battle.deck.hand.find("guarded_step")).pressed.emit()
	check(hud.tutorial_effects.step_source == -1 and not hud.tutorial_effects.visible
		and not hud.next_turn_preview.visible,
		"Останній хід уроку не показує відблиск енергії для відсутнього наступного ходу")
	hud.arena.staged[0].pressed.emit()
	hud.hand.get_child(0).pressed.emit()
	check(spotlight.active_hint == &"tutorial.disrupt" and hud.hand.get_child(0) in spotlight.targets,
		"Після Випаду підсвічено Зрив замаху")
	hud.hand.get_child(0).pressed.emit()
	check(spotlight.active_hint == &"tutorial.disrupted" and hud.turn_forecast in spotlight.targets
		and hud.battle_actions.end_turn_button in spotlight.targets and guide.info.text.contains("7 instead of 11"),
		"Прогноз і кінець ходу підсвічуються після зриву")
	hud.hand.get_child(0).pressed.emit()
	check(hud.tutorial_effects.lunge_bonus == 0 and hud.tutorial_effects.disruption == 1
		and hud.tutorial_effects.exchange.hero_hp_lost == 0, "Випад, зрив і повний блок відповідають прогнозу")
	await end_turn(screen)
	check(hud.ending_menu.text == "Back to map" and hud.ending_menu.has_focus(),
		"Кнопка карти отримує фокус після третього ходу")
	check(not spotlight.visible and hud.get_node("EndingShade").visible, "Перехід використовує одне затемнення")
	check(not guide.visible and hud.ending_story.is_visible_in_tree()
		and not hud.ending_story.text.contains("Stream") and hud.ending_story.text.contains("three rooms"),
		"Підсумок Сторожа дає мету без назви наступної події")
	await capture_localized(screen, "guard")
	hud.ending_menu.pressed.emit()
	await get_tree().process_frame
	check(map.progress.text.contains("0/3") and not map.graph.has_marker_focus()
		and not map.detail.text.contains("Stream") and map.detail.text.contains("Both"),
		"Обидві дороги відкриті без підказки про вміст")
	for id in [STREAM, WHISPER]:
		var marker: Button = map.buttons[id]
		check(marker.get_node("Nervat").visible and not marker.get_node("Portrait").visible
			and not marker.accessibility_name.contains("Stream") and not marker.tooltip_text.contains("Whisper")
			and marker.tooltip_text.contains(Localization.text("maze.accessible")), "Нерозвіданий сусід · " + id)
	await capture_localized(screen, "fork")
	map.select_room(GUARD)
	check(map.room_art.texture == map.cleared_art
		and map.room_title.text == ContentText.title("enemy", "enemy_rotting_guard")
		and not hud.is_visible_in_tree(),
		"Після бою кімната зберігає назву без панелі ворога")
	click_at(map.buttons[ENTRANCE].get_global_rect().get_center())
	click_at(map.confirm_button.get_global_rect().get_center())
	await get_tree().process_frame
	check(screen.run.phase == Phase.EXPLORATION and screen.run.maze.current_id == ENTRANCE
		and map.detail.text.contains("3") and not map.graph.has_marker_focus(), "Вхід з 0/3 не завершує гру")
	click_at(map.buttons[WHISPER].get_global_rect().get_center())
	check(screen.run.maze.current_id == ENTRANCE and map.get_node("%RoomState").text.contains("one passage") and map.confirm_button.disabled,
		"Огляд далекої кімнати пояснює перехід по одному проходу")
	click_at(map.buttons[GUARD].get_global_rect().get_center())
	click_at(map.confirm_button.get_global_rect().get_center())
	await get_tree().process_frame
	check(map.detail.text.contains("Nothing has changed") and not map.graph.has_marker_focus(),
		"Після раннього повернення можна продовжити дослідження")
	if not await visit_from_map(screen, STREAM):
		return
	check(hud.decision_popup.visible and hud.decision_popup.heading.text == "Dim Stream", "Відкрито подію")
	await get_tree().process_frame
	var stream_hint: Label = hud.decision_popup.event_tutorial_hint
	var description: Label = hud.decision_popup.event_description
	check(not guide.visible and stream_hint.is_visible_in_tree() and stream_hint.text.begins_with("Tip:")
		and stream_hint.text.contains("even at full health")
		and stream_hint.get_global_rect().end.y <= description.get_global_rect().position.y
		and stream_hint.get_visible_line_count() == stream_hint.get_line_count(),
		"Англійська підказка Струмка вміщується перед описом і показується один раз")
	var shade: ColorRect = hud.decision_popup.get_node("Shade")
	check(not spotlight.visible and shade.visible, "Подія використовує затемнення свого вікна")
	click_at(Vector2(10, 100))
	check(hud.decision_popup.visible and not shade.visible and stream_hint.is_visible_in_tree(),
		"Клік по тлу прибирає затемнення й лишає підказку та вибір")
	shell.open_pause()
	Localization.apply_locale("uk")
	shell.resume_run()
	await get_tree().process_frame
	check(stream_hint.text.begins_with("Підказка:") and stream_hint.text.contains("при повному здоров’ї")
		and stream_hint.get_visible_line_count() == stream_hint.get_line_count(),
		"Відкрита підказка Струмка оновлюється українською")
	shell.open_pause()
	Localization.apply_locale("en")
	shell.resume_run()
	hud.decision_popup.event_choices.get_child(1).pressed.emit()
	check(not stream_hint.is_visible_in_tree(), "Підказка Струмка зникає після вибору")
	map.select_room(STREAM)
	check(map.visible and map.room_art.texture == CatacombArt.texture("dim_stream")
		and map.room_title.text == "Dim Stream", "Після події видно Струмок")
	if not await visit_from_map(screen, TEMPLE, 5):
		return
	await get_tree().process_frame
	hud.decision_popup.event_choices.get_child(1).pressed.emit()
	await get_tree().process_frame
	map.select_room(TEMPLE)
	check(map.visible and map.room_art.texture == CatacombArt.texture("temple")
		and map.room_title.text == ContentText.title("event", "temple")
		and not map.room_art.get_global_rect().intersects(map.graph.get_global_rect()), "Храм видно поруч із картою")
	check(map.progress.text.contains("2/3") and not map.lesson_popup.visible,
		"До третьої завершеної кімнати пояснення не перекриває карту")
	click_at(map.buttons[STREAM].get_global_rect().get_center())
	check(map.selected_id == STREAM and map.room_title.text == ContentText.title("event", "dim_stream")
		and screen.run.maze.current_id == TEMPLE, "Клік обирає Струмок і не переміщує героя")
	map.buttons[TEMPLE].grab_focus()
	shell.open_pause()
	Localization.apply_locale("uk")
	shell.resume_run()
	await get_tree().process_frame
	check(map.room_title.text == "Мовчазний Храм" and map.room_title.get_visible_line_count() == map.room_title.get_line_count(),
		"Після зміни мови видно повну назву Храму")
	await capture_localized(screen, "temple")
	shell.open_pause()
	Localization.apply_locale("en")
	shell.resume_run()
	if not await visit_from_map(screen, WHISPER, 3):
		return
	check(screen.enemy_intro.visible and screen.enemy_intro.enemy_id == "enemy_catacomb_whisper"
		and not screen.enemy_intro.enemy_arrived_on_revisit, "Шепіт має звичайне представлення")
	await land(screen)
	check(guide.info.text.contains("Rot Wave") and guide.info.text.contains(ContentText.title("card", "defend"))
		and not hud.next_turn_preview.visible,
		"На ході Шепоту є пояснення Хвилі")
	check(spotlight.visible and hud.intent_card in spotlight.targets
		and hud.hand.get_child(0) in spotlight.targets and hud.hand.get_child(1) not in spotlight.targets
		and hud.battle_actions.end_turn_button in spotlight.targets, "Підсвічено намір, Захист і Кінець ходу")
	hud.hand.get_child(0).pressed.emit()
	check(hud.tutorial_effects.exchange == null and not hud.tutorial_effects.visible,
		"Ефекти уроку зі Сторожем не активуються проти Катакомбного Шепоту")
	hud.battle_actions.end_turn_button.pressed.emit()
	var wave = hud.rot_wave_effects
	if check(await wait_until(func(): return wave.stage == wave.Stage.CONTACT), "Хвиля гниття анімується в навчанні"):
		check(wave.outcome == wave.Outcome.PARTIAL_BLOCK and wave.blight_gained == 1,
			"Урок показує частковий блок і одну фактично додану Скверну")
	check(await wait_until(func(): return not screen.resolving) and not wave.visible,
		"Мла згасає до показу руки зі Скверною")
	var blight_card: Button = hud.hand.get_child(4) as Button
	var blight_meter: Control = hud.hero_statuses.get_node("Content/Row/Metrics").get_child(1)
	check(hud.ending_result.text == "Blight in your hand" and hud.ending_menu.text == "Continue"
		and hud.ending_story.text.contains("four of the five") and hud.ending_menu.has_focus(),
		"Показ руки пояснює втрату одного бойового слоту")
	check(spotlight.visible and blight_card in spotlight.targets and blight_meter in spotlight.targets
		and blight_card.focus_mode == Control.FOCUS_NONE and blight_card.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"Підсвічено карту й лічильник без можливості ще одного розіграшу")
	hud.ending_menu.pressed.emit()
	check(hud.ending_menu.text == "Back to map" and hud.ending_menu.has_focus()
		and hud.ending_story.text.contains("Blight +1") and hud.hand.get_child_count() == 0,
		"Після показу руки видно наслідок Хвилі й кнопку карти")
	hud.ending_menu.pressed.emit()
	if not await verify_revisit_ui(shell, screen):
		return
	click_at(map.buttons[ENTRANCE].get_global_rect().get_center())
	click_at(map.confirm_button.get_global_rect().get_center())
	check(hud.ending_menu.text == "Main Menu" and hud.ending_menu.has_focus()
		and screen.run.is_complete() and not screen.has_unfinished_run(), "Фінал біля входу")
	await get_tree().process_frame
	var ending_story: Label = hud.ending_story
	var paragraphs := ending_story.text.split("\n\n")
	check(not guide.visible and paragraphs.size() == 2 and paragraphs[-1].contains("main menu")
		and ending_story.get_visible_line_count() == ending_story.get_line_count()
		and ending_story.get_global_rect().end.y < hud.ending_menu.get_global_rect().position.y,
		"Фінальне пояснення вміщується окремим абзацом перед кнопкою")
	await capture_localized(screen, "complete")
	hud.ending_menu.pressed.emit()
	check(shell.battle == null and shell.intro == null and shell.menu.visible and menu.has_focus(),
		"Фінальна кнопка повертає до головного меню та відновлює фокус")
	menu.pressed.emit()
	var before_restart: RunScreen = shell.battle
	shell.open_pause()
	shell.do_pause_transition(&"restart")
	check(shell.battle != null and shell.battle != before_restart and shell.battle.run is TutorialRun
		and shell.battle.run.phase == Phase.EXPLORATION and shell.battle.maze_map.visible
		and shell.battle.run.maze.steps == 0 and not get_tree().paused, "Перезапуск із паузи повертає до входу")
	if shell.battle != null:
		shell.return_to_menu()
	check(menu.has_focus(), "Повернення з навчання відновлює фокус на кнопці меню")
	shell.menu_music.stop()
	shell.menu_click.stop()
	shell.queue_free()
	Localization.apply_locale(initial_locale)
	await get_tree().process_frame
	# Аудіомікшер звільняє зупинені потоки асинхронно.
	await get_tree().create_timer(0.10).timeout

func verify_guard_contact(shell: Node, screen: RunScreen) -> void:
	var fx = screen.hud.tutorial_effects
	if not check(await wait_until(func(): return fx.stage == fx.Stage.CONTACT), "Карти зіткнулися"):
		return
	check(fx.visible and fx.exchange == screen.hud.journal.active_summary
		and fx.exchange.hero_block_used == 5 and fx.exchange.hero_hp_lost == 2,
		"Частковий блок та рана використовують результат із журналу")
	shell.open_pause()
	var elapsed: float = fx.elapsed
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused and fx.elapsed == elapsed and fx.visible, "Пауза зупиняє рух щита й клинка")
	shell.resume_run()
	check(await wait_until(func(): return fx.elapsed > elapsed) and screen.run.battle.turn_history.size() == 1,
		"Після паузи рух продовжується без повторного удару")

func verify_vow_preview(screen: RunScreen) -> void:
	var hud = screen.hud
	var fx = hud.tutorial_effects
	check(fx.vow_source == 0 and fx.empowered_card == 1 and hud.arena.staged[0] in hud.tutorial_spotlight.targets,
		"Обітниця й підсилений Удар одночасно видимі в підказці")
	hud.arena.staged[1].pressed.emit()
	check(not fx.visible and fx.empowered_card == -1, "Повернення атаки прибирає відблиск пари")
	await wait_until(func(): return hud.deck_motion.active_returns.is_empty())
	hud.hand.get_child(screen.run.battle.deck.hand.find("defend")).pressed.emit()
	hud.hand.get_child(screen.run.battle.deck.hand.find("strike")).pressed.emit()
	check(fx.vow_source == 0 and fx.empowered_card == 2 and fx.exchange.attacks[0].empower == 3,
		"Проміжний Захист не перехоплює бонус Обітниці")
	hud.arena.staged[1].pressed.emit()
	check(fx.empowered_card == 1, "Після повернення Захисту відблиск рухається разом з Ударом")

func verify_step_preview(screen: RunScreen) -> void:
	var hud = screen.hud
	var fx = hud.tutorial_effects
	var cards := screen.run.battle.deck
	hud.hand.get_child(cards.hand.find("guarded_step")).pressed.emit()
	check(fx.step_source == 1 and fx.exchange.step_energy == 1 and fx.stage == fx.Stage.PREVIEW
		and fx.next_turn_values.is_visible_in_tree() and fx.next_turn_values.text.contains("Energy 4")
		and hud.arena.staged[1] in hud.tutorial_spotlight.targets,
		"Захист і Вартовий Крок дають один відблиск та 4 ЕН у прогнозі")
	var attack_index := cards.hand.find("strike")
	hud.hand.get_child(attack_index).pressed.emit()
	check(fx.step_source == -1 and fx.exchange.step_energy == 0 and not fx.visible,
		"Додавання атаки одразу гасить відблиск бонусу")
	hud.arena.staged[2].pressed.emit()
	check(fx.step_source == 1 and fx.exchange.step_energy == 1 and fx.visible,
		"Повернення атаки відновлює відблиск енергії")
	hud.arena.staged[1].pressed.emit()
	check(fx.step_source == -1 and not fx.visible, "Повернення Кроку прибирає його ефект")
	check(await wait_until(func(): return hud.deck_motion.active_returns.is_empty()),
		"Карти повертаються в руку після перевірки Кроку")

func visit_from_map(screen: RunScreen, id: String, face := 0, animate := false) -> bool:
	await get_tree().process_frame
	var map = screen.maze_map
	var marker := map.buttons.get(id) as Button
	if not check(map.visible and marker != null, "Ціль доступна на навчальній карті · " + id):
		return false
	click_at(marker.get_global_rect().get_center())
	click_at(map.confirm_button.get_global_rect().get_center())
	if face == 0:
		return check(screen.run.phase == Phase.EVENT, "Стабільна кімната відкривається без кидка")
	if not check(screen.run.phase == Phase.ROOM_REVEAL and screen.run.maze.reveal_face() == face,
		"Перехід запускає кімнатний кидок · %s · %d" % [id, face]):
		return false
	if animate:
		return check(await wait_until(func() -> bool: return screen.enemy_intro.visible or screen.run.phase != Phase.ROOM_REVEAL),
			"Кубик фізично завершує кидок і підлітає до центру")
	screen._on_room_landed(screen.run.roll_id)
	return true

func verify_dice_lesson(screen: RunScreen) -> bool:
	await get_tree().process_frame
	var map = screen.maze_map
	var marker: Button = map.buttons[GUARD]
	var token := screen.run.roll_id
	click_at(marker.get_global_rect().get_center())
	check(not map.lesson_popup.visible and screen.run.roll_id == token, "Вибір кімнати не запускає рух чи урок")
	click_at(marker.get_global_rect().get_center(), true)
	await get_tree().process_frame
	var body: Label = map.lesson_popup.get_node("%LessonBody")
	check(map.lesson_popup.is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null
		and screen.run.roll_id == token and screen.run.maze.current_id == ENTRANCE
		and body.text.contains("ризикована подія") and body.text.contains("намір ворога")
		and body.text.contains("під колоду") and body.get_visible_line_count() == body.get_line_count(),
		"Перед першим кидком видно пояснення кімнатних і бойових кидків")
	click_at(marker.get_global_rect().get_center(), true)
	screen.refresh()
	check(map.lesson_popup.visible and screen.run.roll_id == token,
		"Попап блокує повторний клік по кімнаті та не запускає кидок")
	await capture_localized(screen, "dice-lesson")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	get_viewport().push_input(tab, true)
	tab = tab.duplicate()
	tab.pressed = false
	get_viewport().push_input(tab, true)
	check(map.lesson_continue.has_focus() and screen.run.roll_id == token,
		"Tab дає перейти до кнопки уроку без запуску кидка")
	click_at(map.lesson_continue.get_global_rect().get_center())
	if not check(not map.lesson_popup.visible and screen.run.phase == Phase.ROOM_REVEAL
		and screen.run.maze.current_id == GUARD and screen.run.roll_id == token + 1
		and screen.run.maze.reveal_face() == 1 and screen.room_reveal.visible and not screen.hud.is_visible_in_tree(),
		"Підтвердження один раз запускає перехід і перший кидок"):
		return false
	screen._on_room_landed(screen.run.roll_id)
	return true

func verify_revisit_ui(shell: Node, screen: RunScreen) -> bool:
	await get_tree().process_frame
	var map = screen.maze_map
	var lesson: Control = map.lesson_popup
	var body: Label = lesson.get_node("%LessonBody")
	check(lesson.is_visible_in_tree() and map.progress.text.contains("3/3") and get_viewport().gui_get_focus_owner() == null
		and body.text.contains("three new rooms") and body.text.contains("“?”") and body.text.contains("die roll")
		and body.text.contains("1–3") and body.text.contains("4–5") and body.text.contains("6 —"),
		"При 3/3 попап пояснює поріг, позначку і всі результати кидка")
	var room_before: String = screen.run.maze.current_id
	click_at(map.buttons[GUARD].get_global_rect().get_center())
	check(screen.run.maze.current_id == room_before and lesson.visible,
		"Натискання кімнати під попапом не запускає перехід")
	shell.open_pause()
	Localization.apply_locale("uk")
	shell.resume_run()
	await get_tree().process_frame
	check(lesson.is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null
		and body.text.contains("три нові кімнати") and body.get_visible_line_count() == body.get_line_count(),
		"Після паузи попап вміщує український текст і не призначає фокус")
	await capture_localized(screen, "revisit-lesson")
	Localization.apply_locale("en")
	click_at(map.lesson_continue.get_global_rect().get_center())
	screen.refresh()
	check(not lesson.visible and get_viewport().gui_get_focus_owner() == null,
		"Закриття попапа лишає фокус вільним")
	check(map.buttons[GUARD].get_node("Revisit").visible
		and map.detail.text.contains("4–5") and map.detail.get_visible_line_count() == map.detail.get_line_count(),
		"Карта виділяє ? і вміщує пояснення повторного кидка")
	await capture_localized(screen, "revisit-map")
	if not await visit_from_map(screen, GUARD, 2, true):
		return false
	var board := screen.room_reveal.board as BoardView
	var slot := screen.room_reveal.result_marker
	check(screen.enemy_intro.visible and not screen.enemy_intro.auto_dismiss
		and screen.enemy_intro.unchanged_room and board.die.visible
		and board.die.face_normal(2).dot(board.camera.global_basis.z) > 0.75
		and board.camera.unproject_position(board.die.global_position).distance_to(slot.get_global_transform_with_canvas().origin) < 0.5,
		"Після руху видно грань 2 і попап порожньої кімнати")
	await capture_localized(screen, "unchanged")
	screen.enemy_intro.continue_button.pressed.emit()
	await get_tree().process_frame
	return check(map.visible and not map.graph.has_marker_focus() and map.progress.text.contains("3/3")
		and not lesson.visible and not map.buttons[GUARD].get_node("Revisit").visible,
		"Після перевірки кімнати карта відкривається без фокусу, попап не повторюється")

func capture_localized(screen: RunScreen, name: String) -> void:
	if captures.is_empty() or DisplayServer.get_name() == "headless":
		return
	var original := TranslationServer.get_locale()
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		screen.hud.relocalize_battle()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		var filename := "%s-%s.png" % [name, locale]
		check(frame.save_png(captures.path_join(filename)) == OK, "Збережено кадр · " + filename)
	Localization.apply_locale(original)
	screen.hud.relocalize_battle()
	await get_tree().process_frame

func land(screen: RunScreen) -> void:
	if screen.enemy_intro.visible:
		screen.enemy_intro.continue_button.pressed.emit()
	screen._on_landed(screen.run.roll_id)
	check(await wait_until(func() -> bool: return not screen.resolving), "Анімація роздачі завершується")

func end_turn(screen: RunScreen) -> void:
	screen.hud.battle_actions.end_turn_button.pressed.emit()
	check(await wait_until(func() -> bool: return not screen.resolving), "Анімація обміну завершується")

func wait_until(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 6000
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return predicate.call()

func click_at(position: Vector2, double_press := false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	get_viewport().push_input(motion, true)
	var click := InputEventMouseButton.new()
	click.position = position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.double_click = double_press
	get_viewport().push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	release.double_click = false
	get_viewport().push_input(release, true)

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok
