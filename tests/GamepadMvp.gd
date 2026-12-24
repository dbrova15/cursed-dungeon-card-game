extends Node

const SHELL := preload("res://game/bootstrap/GameShell.tscn")
const P := DungeonRun.Phase
const DIRECTIONS := {
	SIDE_LEFT: JOY_BUTTON_DPAD_LEFT,
	SIDE_TOP: JOY_BUTTON_DPAD_UP,
	SIDE_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	SIDE_BOTTOM: JOY_BUTTON_DPAD_DOWN,
}

var checks := 0
var failures := 0

func _ready() -> void:
	Localization.apply_locale("uk")
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	verify.call_deferred()

func verify() -> void:
	var shell := SHELL.instantiate()
	add_child(shell)
	await get_tree().process_frame
	await verify_menu(shell)
	if shell.battle != null:
		var screen: RunScreen = shell.battle
		await verify_battle(shell, screen)
		await verify_choices(screen)
		await verify_ritual(screen)
		screen.run.phase = P.LOST
		screen.refresh()
		await get_tree().process_frame
		await press(JOY_BUTTON_A)
		check(shell.battle == null and shell.menu.visible, "A повертається з підсумків до головного меню")
	if get_tree().paused:
		get_tree().paused = false
	shell.queue_free()
	# Аудіомікшер звільняє зупинені потоки асинхронно.
	await get_tree().create_timer(0.10).timeout
	print("Геймпад · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_menu(shell: Node) -> void:
	var menu: Control = shell.menu
	check(menu.new_game.has_focus() and not menu.new_game.has_focus(true),
		"Нова гра відкриває навігацію без видимої рамки фокуса")
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = 0.9
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	await get_tree().process_frame
	stick = InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	await get_tree().process_frame
	check(menu.get_node("%Tutorial").has_focus(true), "Лівий стік показує фокус і переводить його на Навчання")
	await press(JOY_BUTTON_DPAD_DOWN)
	var help_button := menu.get_node("%OpenHelp") as Button
	check(help_button.has_focus(), "Правила розташовано одразу після Навчання")
	await press(JOY_BUTTON_A)
	check(menu.help.is_visible_in_tree(), "A відкриває вибрану сторінку")
	await press(JOY_BUTTON_B)
	check(help_button.has_focus(), "B повертає зі сторінки й відновлює фокус")
	await verify_pointer_focus(menu, help_button)
	check(await navigate_to(menu.get_node("%OpenSettings")), "Налаштування доступні хрестовиною")
	await press(JOY_BUTTON_A)
	check(menu.settings.visible and menu.settings.is_ancestor_of(focused()), "Фокус входить у налаштування")
	check(await navigate_to(menu.settings.get_node("%Windowed"))
		and await navigate_to(menu.settings.get_node("%Fullscreen")), "Обидва режими екрана доступні хрестовиною")
	await press(JOY_BUTTON_B)
	check(await navigate_to(menu.get_node("%OpenHelp")), "Довідка доступна хрестовиною")
	await press(JOY_BUTTON_A)
	await press(JOY_BUTTON_DPAD_DOWN)
	check(menu.help.visible and menu.help.get_node("%RulesScroll").scroll_vertical > 0, "Хрестовина прокручує довідку")
	await press(JOY_BUTTON_B)
	check(await navigate_to(menu.get_node("%NewGame")), "Нова гра доступна хрестовиною")
	await press(JOY_BUTTON_A)
	var selection: CharacterSelection = shell.character_selection
	check(selection.visible and shell.battle == null and selection.hero_cards[0].has_focus(),
		"A відкриває вибір і фокусує портрет Вартового")
	if not selection.visible:
		return
	await press(JOY_BUTTON_DPAD_RIGHT)
	await press(JOY_BUTTON_A)
	check(selection.selected_id == "punisher" and selection.start_button.disabled
		and not selection.start_button.visible, "Карателя можна переглянути геймпадом, запуск відсутній")
	await press(JOY_BUTTON_DPAD_LEFT)
	await press(JOY_BUTTON_A)
	check(await navigate_to(selection.start_button), "Підтвердження Вартового доступне хрестовиною")
	selection.transition_seconds = 0.0
	await press(JOY_BUTTON_A)
	check(shell.intro != null and shell.intro.continue_button.has_focus() and shell.battle == null,
		"A відкриває вступ і фокусує кнопку підтвердження")
	if shell.intro == null:
		return
	shell.intro.fade_out_seconds = 0.0
	await press(JOY_BUTTON_A)
	check(await wait_until(func(): return shell.battle != null) and shell.intro == null and not menu.visible,
		"A підтверджує вступ і запускає забіг")

func verify_pointer_focus(menu: Control, help_button: Button) -> void:
	click(help_button)
	await get_tree().process_frame
	var help_focus := focused()
	check(help_focus != null and menu.help.is_ancestor_of(help_focus)
		and not help_focus.has_focus(true),
		"Після кліку фокус у Правилах працює без рамки")
	click(menu.back)
	await get_tree().process_frame
	check(help_button.has_focus() and not help_button.has_focus(true),
		"Після повернення мишею кнопка Правил не має підсвічування фокуса")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(menu.get_node("%OpenSettings").has_focus(true),
		"Геймпад відновлює видиму рамку фокуса")

func verify_battle(shell: Node, screen: RunScreen) -> void:
	var run := screen.run
	var hud = screen.hud
	var revision := run.revision
	await press(JOY_BUTTON_START)
	check(get_tree().paused and shell.pause_menu.visible, "Menu відкриває паузу")
	await press(JOY_BUTTON_B)
	check(not get_tree().paused and run.revision == revision, "B поновлює забіг без дій у бою")
	check(screen.enemy_intro.visible and screen.enemy_intro.continue_button.has_focus(),
		"Геймпад після паузи фокусує кнопку «До бою»")
	await press(JOY_BUTTON_A)
	check(not screen.enemy_intro.visible, "A підтверджує представлення ворога")
	if not await wait_until(func(): return run.phase == P.MULLIGAN and not screen.resolving):
		check(false, "Початкова роздача завершилася")
		return
	var first := hud.hand.get_child(0) as Button
	check(first.has_focus(), "Фокус з’являється на стартовій руці після роздачі")
	await press(JOY_BUTTON_A)
	check(hud.selected == [0], "A позначає карту для заміни")
	await press(JOY_BUTTON_A)
	check(hud.selected.is_empty(), "A знімає позначку з карти")
	click(first)
	await get_tree().process_frame
	check(hud.selected == [0] and first.has_focus() and not first.has_focus(true),
		"Клік позначає карту для заміни без рамки фокуса")
	await press(JOY_BUTTON_A)
	check(hud.selected.is_empty() and first.has_focus(true),
		"Геймпад знімає позначку та відновлює рамку фокуса карти")
	check(await navigate_to(hud.mulligan_confirm), "Підтвердження руки доступне хрестовиною")
	await press(JOY_BUTTON_A)
	if not await wait_until(func(): return run.phase == P.PLAY and not screen.resolving):
		check(false, "Підтвердження руки почало планування")
		return
	var card := focused() as Button
	check(card != null and card.get_parent() == hud.hand and not card.disabled, "Планування фокусує доступну карту")
	if card == null or card.get_parent() != hud.hand:
		return
	var inspect_hint: Label = hud.navigation.inspect_hint
	check(inspect_hint.is_visible_in_tree() and inspect_hint.text == Localization.text("hud.inspect_hint")
		and inspect_hint.get_focus_mode_with_override() == Control.FOCUS_NONE, "Вибрана карта показує підказку X без додаткового фокуса")
	var hint_bounds := inspect_hint.get_global_rect()
	var next_preview: Control = hud.next_turn_preview
	var forecast_bounds: Rect2 = hud.turn_forecast.get_global_rect()
	check(next_preview.visible and hint_bounds.position.x >= forecast_bounds.end.x
		and not hint_bounds.intersects(forecast_bounds) and screen.get_viewport_rect().encloses(hint_bounds)
		and hint_bounds.end.y <= hud.hand.get_global_rect().position.y,
		"Підказка X лишається поруч із прогнозом і не перекриває його")
	card.release_focus()
	check(not inspect_hint.is_visible_in_tree(), "Підказка X зникає, коли фокуса немає")
	card.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	check(not inspect_hint.is_visible_in_tree(), "Клавіатура приховує підказку геймпада")
	key = key.duplicate() as InputEventKey
	key.pressed = false
	Input.parse_input_event(key)
	await press(JOY_BUTTON_Y)
	check(not hud.navigation.details.visible, "Y стандартного геймпада не відкриває опис")
	await press(JOY_BUTTON_X)
	check(inspect_hint.is_visible_in_tree() and hud.navigation.details.visible and hud.navigation.description.text == card.tooltip_text,
		"X показує повний ефект карти")
	var details: PanelContainer = hud.navigation.details
	var screen_center := screen.get_viewport_rect().get_center()
	check(details.get_global_rect().get_center().distance_to(screen_center) <= 1.0,
		"Відкритий опис карти розташований по центру екрана")
	await press(JOY_BUTTON_A)
	check(run.battle.prepared.size() == 1 and not hud.navigation.details.visible and focused() != null,
		"A готує рівно одну карту й залишає доступний фокус")
	if run.battle.prepared.is_empty():
		return
	var staged: Button = hud.arena.staged[0]
	check(staged.get_focus_mode_with_override() == Control.FOCUS_NONE, "Карта в польоті не приймає фокус")
	await wait_until(func(): return hud.arena.arrivals.is_empty())
	check(await navigate_to(staged), "Підготовлена карта доступна хрестовиною")
	await press(JOY_BUTTON_A)
	check(run.battle.prepared.is_empty() and focused() != null, "A повертає карту з арени")
	await wait_until(func(): return hud.deck_motion.active_returns.is_empty())
	for display: Control in [hud.card_summary, hud.hero_statuses, hud.enemy_statuses, hud.get_node("Oath")]:
		check(display.get_focus_mode_with_override() == Control.FOCUS_NONE and not await navigate_to(display),
			"Хрестовина пропускає інформаційний вузол %s" % display.name)
	check(await navigate_to(hud.intent_card), "Намір ворога доступний хрестовиною")
	await press(JOY_BUTTON_X)
	check(hud.navigation.description.text == hud.intent_card.tooltip_text, "X показує опис наміру ворога")
	check(details.get_global_rect().get_center().distance_to(screen_center) <= 1.0,
		"Опис наміру лишається по центру після зміни тексту")
	var turn := DungeonBattle.TurnResult.new()
	turn.number = 1
	turn.enemy_hp_lost = 2
	run.battle.turn_history.append(turn)
	check(await navigate_to(hud.journal.button), "Журнал доступний хрестовиною")
	await press(JOY_BUTTON_A)
	check(hud.journal.panel.visible, "A відкриває журнал")
	check(focused() == hud.journal.panel.get_node("Column/Header/Close") and not inspect_hint.is_visible_in_tree(),
		"Кнопка без опису отримує фокус без підказки X")
	var turn_row: Control = hud.journal.panel.rows.get_child(0)
	await press(JOY_BUTTON_DPAD_DOWN)
	check(turn_row.get_node("Toggle").has_focus(), "Хрестовина переходить із закриття до ходу")
	await press(JOY_BUTTON_A)
	check(turn_row.get_node("Detail").is_visible_in_tree(), "A розгортає подробиці ходу")
	await press(JOY_BUTTON_A)
	check(not turn_row.get_node("Detail").is_visible_in_tree(), "A згортає подробиці ходу")
	await press(JOY_BUTTON_B)
	check(not hud.journal.panel.visible and hud.journal.button.has_focus(), "B закриває журнал і відновлює фокус")
	run.battle.turn_history.pop_back()
	check(await navigate_to(hud.battle_actions.escape_button), "Кнопка втечі доступна хрестовиною")
	check(inspect_hint.is_visible_in_tree(), "Підказка X враховує доступний опис кнопки втечі")
	await press(JOY_BUTTON_A)
	check(run.phase == P.ESCAPE, "A відкриває підтвердження втечі")
	var stay: Button = hud.choice_panel.choices.get_child(0)
	var flee: Button = hud.choice_panel.choices.get_child(1)
	check(stay.has_focus(), "Фокус підтвердження втечі починається з безпечної дії")
	await press(JOY_BUTTON_DPAD_RIGHT)
	check(flee.has_focus(), "Хрестовина переводить фокус на підтвердження втечі")
	await press(JOY_BUTTON_DPAD_LEFT)
	check(stay.has_focus(), "Хрестовина повертає фокус на скасування")
	await press(JOY_BUTTON_B)
	check(run.phase == P.PLAY, "B скасовує втечу")
	check(await navigate_to(hud.battle_actions.end_turn_button), "Кінець ходу доступний хрестовиною")
	var battle := run.battle
	await press(JOY_BUTTON_A)
	check(await wait_until(func(): return battle.turn_history.size() == 1 and not screen.resolving),
		"A завершує рівно один хід")
	await wait_until(func(): return run.phase != P.ROLL_INTENT and not screen.resolving)

func verify_choices(screen: RunScreen) -> void:
	var run := screen.run
	var popup = screen.hud.decision_popup
	run.route[1] = {"kind": "event", "id": "forgotten_diary", "risky": false}
	run.route[2] = {"kind": "battle", "id": "enemy_rotting_guard"}
	run.next_room()
	screen.refresh()
	await get_tree().process_frame
	var revision := run.revision
	await press(JOY_BUTTON_B)
	check(run.phase == P.EVENT and run.revision == revision, "B не пропускає подію")
	await press(JOY_BUTTON_A)
	check(run.phase == P.REWARD and popup.has_focus(), "A обирає читання й відкриває нагороди з нейтральним фокусом")
	if run.phase != P.REWARD:
		return
	run.reward_ids.assign(["purified_vow", "bitter_potion", "forbidden_ritual"])
	screen.refresh()
	await get_tree().process_frame
	await press(JOY_BUTTON_A)
	check(run.phase == P.REWARD and popup.has_focus(), "A без вибраної нагороди не витрачає її")
	await press(JOY_BUTTON_DPAD_RIGHT)
	check(popup.rewards.get_child(0).get_child(0).has_focus(), "Хрестовина переводить нейтральний фокус на нагороду")
	await press(JOY_BUTTON_X)
	check(run.phase == P.REWARD and not screen.hud.navigation.details.visible
		and not screen.hud.navigation.inspect_hint.visible, "X не розкриває закриту нагороду")
	await press(JOY_BUTTON_A)
	if not await wait_until(func(): return popup.reward_result.is_visible_in_tree()):
		check(false, "A відкриває три нагороди й опис вибраної")
		return
	check(run.phase == P.REWARD and popup.reward_ok.has_focus() and popup.reward_name.text == "Очищений Обіт",
		"A на закритій карті показує нагороду й фокусує підтвердження")
	await press(JOY_BUTTON_B)
	check(run.phase == P.REWARD and popup.reward_ok.has_focus(), "B залишає вікно відкритим")
	await press(JOY_BUTTON_A)
	check(run.phase == P.TARGET, "A на ОК переходить до вибору карти для очищення")
	if run.phase != P.TARGET:
		return
	await press(JOY_BUTTON_B)
	check(run.phase == P.REWARD and popup.reward_ok.has_focus(), "B у виборі карти повертає до відкритих нагород і кнопки підтвердження")
	await press(JOY_BUTTON_A)
	var target: Button = popup.target_grid.get_child(-1)
	check(await navigate_to(target), "Остання карта у вікні очищення доступна хрестовиною")
	var grid_window: Rect2 = popup.target_scroll.get_global_rect()
	check(grid_window.encloses(target.get_global_rect()), "Сітка прокручується до сфокусованої карти")
	await press(JOY_BUTTON_A)
	check(target.button_pressed and not popup.confirm.disabled, "A позначає карту для очищення")
	check(await navigate_to(popup.confirm), "Підтвердження очищення доступне хрестовиною")
	var deck_size := run.cards.size()
	await press(JOY_BUTTON_A)
	check(run.cards.size() == deck_size - 1 and run.room == 2 and not popup.visible,
		"A застосовує очищення й переходить до наступної кімнати")
	await press(JOY_BUTTON_A)

func verify_ritual(screen: RunScreen) -> void:
	var run := screen.run
	var popup = screen.hud.decision_popup
	run.start(9)
	run.route[1] = {"kind": "battle", "id": "enemy_rotting_guard"}
	run.hero.hp = 5
	run.add_corruption(1)
	run.reward_ids.assign(["forbidden_ritual", "rest", "blade"])
	run.reward_source = "battle"
	run.phase = P.REWARD
	screen.refresh()
	await get_tree().process_frame
	await press(JOY_BUTTON_DPAD_RIGHT)
	await press(JOY_BUTTON_A)
	if not await wait_until(func(): return popup.reward_result.is_visible_in_tree()):
		check(false, "A відкриває опис Ритуалу")
		return
	check(popup.reward_ok.has_focus() and "−4 HP" in popup.reward_description.text
		and "Видалити 1 карту Скверни" in popup.reward_description.text and run.hero.hp == 5,
		"Геймпад фокусує підтвердження після показу ціни й кількості")
	await press(JOY_BUTTON_A)
	check(run.phase == P.ROLL_INTENT and run.hero.hp == 1 and "corruption" not in run.cards
		and not popup.visible and screen.enemy_intro.visible,
		"A застосовує Ритуал і відкриває представлення наступного ворога")
	await press(JOY_BUTTON_A)

func navigate_to(target: Control) -> bool:
	var start := focused()
	if not is_instance_valid(start):
		return false
	var pending: Array[Control] = [start]
	var routes := {start: []}
	while not pending.is_empty():
		var current := pending.pop_front() as Control
		var route: Array = routes[current]
		if current == target:
			for button: JoyButton in route:
				await press(button)
			return target.has_focus()
		for side: Side in DIRECTIONS:
			var next := current.find_valid_focus_neighbor(side)
			if next != null and not routes.has(next) and not (next is BaseButton and next.disabled):
				pending.append(next)
				routes[next] = route + [DIRECTIONS[side]]
	return false

func focused() -> Control:
	return get_viewport().gui_get_focus_owner()

func click(control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		get_viewport().push_input(event, true)

func press(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame

func wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 8000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return condition.call()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
