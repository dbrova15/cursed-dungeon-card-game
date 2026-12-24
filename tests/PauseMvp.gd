extends Node

const P := DungeonRun.Phase
const SHELL := preload("res://game/bootstrap/GameShell.tscn")

var shell: Node
var battle: Node
var hud: Control
var pause_menu: Control
var run: DungeonRun
var checks := 0
var failures := 0

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	verify.call_deferred()

func verify() -> void:
	var initial: GamePreferences = GameRoot.preferences
	var path := "user://pause-mvp-%d.cfg" % Time.get_ticks_usec()
	GameRoot.preferences = GamePreferences.new(path)
	GameRoot.preferences.locale = "uk"
	Localization.apply_locale(GameRoot.preferences.locale)
	shell = SHELL.instantiate()
	add_child(shell)
	pause_menu = shell.pause_menu
	await frames()
	check(shell.menu.get_node("%QuitGame").text == "Вийти з гри", "Вихід є в головному меню")
	await start_new_game()
	battle = shell.battle
	if battle != null:
		hud = battle.hud
		run = battle.run
		await verify_enemy_intro()
		await verify_roll_and_deal()
		if run.phase == P.MULLIGAN:
			await verify_mulligan_and_settings()
		if run.phase == P.PLAY:
			await verify_exchange()
			await verify_decisions()
		await verify_transitions()
	else:
		check(false, "Забіг запустився")
	GameRoot.preferences = initial
	Localization.apply_locale(initial.locale)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	shell.menu_music.stop()
	shell.menu_click.stop()
	shell.queue_free()
	# Аудіомікшер звільняє зупинені потоки асинхронно.
	await get_tree().create_timer(0.10).timeout
	print("Меню паузи · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_enemy_intro() -> void:
	var intro: Control = battle.enemy_intro
	var before := snapshot()
	escape()
	var remaining: float = intro.timer.time_left
	intro.continue_button.pressed.emit()
	await get_tree().create_timer(0.15).timeout
	var resume: Button = pause_menu.get_node("%Resume")
	check(resume.has_focus() and resume.text == "Продовжити"
		and pause_menu.get_node("%NewGame").text == "Почати заново"
		and resume.size.y > pause_menu.get_node("%NewGame").size.y,
		"Продовження має перший фокус і більшу кнопку")
	check(get_tree().paused and intro.visible and intro.timer.time_left == remaining and snapshot() == before,
		"Пауза зупиняє таймер попапу ворога та блокує підтвердження")
	click(resume)
	check(not get_tree().paused and intro.continue_button.has_focus(), "Продовження повертає фокус на «До бою»")
	intro.continue_button.pressed.emit()

func verify_roll_and_deal() -> void:
	await frames()
	var slot: Control = hud.pause_slot
	var button: Button = shell.pause_access.button
	var button_bounds := button.get_global_rect()
	check(button_bounds.is_equal_approx(slot.get_global_rect())
		and button.tooltip_text == "Меню · Esc", "Кнопка меню відповідає слоту HUD")
	check(hud.get_node("TopStrip").get_global_rect().encloses(button_bounds)
		and button_bounds.end.y < hud.enemy_statuses.get_global_rect().position.y
		and button_bounds.end.y < hud.get_node("EnemyNiche").get_global_rect().position.y
		and button.text.is_empty() and button.icon != null,
		"Кнопка меню з піктограмою знаходиться у верхній планці над ворогом")
	var board := battle.get_node("Board")
	var die_pose: Transform3D = board.die.transform
	var die_velocity: Vector3 = board.die.linear_velocity
	var token: int = board.active_token
	check(token == run.roll_id, "Фізичний кидок активний перед паузою")
	var before := snapshot()
	click(button)
	check(get_tree().paused and pause_menu.visible and not shell.pause_access.visible,
		"Клік по піктограмі відкриває одну модальну паузу")
	shell.open_pause()
	battle._on_action("end", null, run.revision)
	await get_tree().create_timer(0.15).timeout
	check(snapshot() == before and board.active_token == token and board.die.transform == die_pose
		and board.die.linear_velocity == die_velocity and board.dice_audio.voice_count() == 0,
		"Кубик, випадковість і стан забігу завмерли")
	escape()
	check(not get_tree().paused and not pause_menu.visible, "Esc відновлює забіг")
	if not await wait_until(func(): return run.phase == P.MULLIGAN):
		return
	# Роздача чекає кадрів компонування перед створенням руху.
	escape()
	var hand_before: Control = hud.hand.get_child(0)
	var hand_position := hand_before.position
	await get_tree().create_timer(0.15).timeout
	check(battle.resolving and hud.hand.get_child(0) == hand_before
		and hand_before.modulate.a == 0.0 and hand_before.position == hand_position,
		"Відкладена роздача не починає рух під паузою")
	escape()
	if await wait_until(func(): return hud.deck_motion.get_child_count() > 0):
		var flying_back: TextureRect = hud.deck_motion.get_child(0)
		await get_tree().create_timer(0.12).timeout
		var flight_position := flying_back.position
		escape()
		await get_tree().create_timer(0.12).timeout
		check(flying_back.position == flight_position and battle.resolving,
			"Пауза зупиняє вже запущену роздачу")
		escape()
	await wait_until(func(): return not battle.resolving)
	check(hand_before.modulate.a == 1.0 and run.phase == P.MULLIGAN, "Роздача завершилася після паузи")

func verify_mulligan_and_settings() -> void:
	var card: Button = hud.hand.get_child(0)
	card.button_pressed = true
	card.grab_focus()
	var name_before: String = card.get_node("Name").text
	var before := snapshot()
	escape()
	click(card)
	battle._on_action("keep", [], run.revision)
	check(snapshot() == before and hud.selected == [0] and not card.has_focus(),
		"Фон не приймає ні клік, ні команду, а вибір збережено")
	pause_menu.get_node("%LoadGame").pressed.emit()
	check(pause_menu.load_note.visible and pause_menu.load_note.text.contains("розробці"), "Пауза має заглушку завантаження")
	escape()
	check(pause_menu.get_node("%LoadGame").has_focus(), "Esc повертає фокус з підекрана")
	pause_menu.get_node("%OpenHelp").pressed.emit()
	var help: Control = pause_menu.help
	check(help.visible and help.get_node("%RulesScroll").has_focus(), "Довідка в паузі приймає фокус")
	help.get_node("%CatalogButton").pressed.emit()
	await frames()
	var catalog: Control = help.get_node("%CardCatalog")
	check(catalog.visible and catalog.get_node("%Category").visible and not catalog.get_node("%CategoryTabs").visible
		and pause_menu.get_node("%Title").text == "Каталог карт", "Каталог у вузькій паузі показує закріплений список")
	escape()
	check(get_tree().paused and help.visible and not catalog.visible and help.get_node("%RulesScroll").has_focus(),
		"Esc із каталогу в паузі повертає до правил")
	escape()
	check(get_tree().paused and pause_menu.get_node("%OpenHelp").has_focus(), "Esc із правил повертає у меню паузи")
	var panel: Control = pause_menu.get_node("Frame")
	var pause_bounds := panel.get_global_rect()
	pause_menu.get_node("%OpenSettings").pressed.emit()
	var settings: ScrollContainer = pause_menu.settings
	check(settings.get_node_or_null("Fields/Difficulty") == null and settings.get_node("%Ukrainian").has_focus(),
		"Налаштування паузи фокусують активну мову")
	var fullscreen: Button = settings.get_node("%Fullscreen")
	fullscreen.pressed.emit()
	check(fullscreen.is_visible_in_tree() and fullscreen.button_pressed
		and GameRoot.preferences.fullscreen and get_tree().paused,
		"Режим екрана можна змінити, поки бій на паузі")
	settings.get_node("%Windowed").pressed.emit()
	var effects: HSlider = settings.get_node("%AudioMixer/SFX")
	var effects_bus := AudioServer.get_bus_index(&"SFX")
	var base_db := AudioServer.get_bus_volume_db(effects_bus)
	effects.value = 60
	check(get_tree().paused and is_equal_approx(AudioServer.get_bus_volume_db(effects_bus), base_db + linear_to_db(0.6)),
		"Налаштування паузи негайно змінюють рівень ефектів")
	settings.get_node("%English").pressed.emit()
	await frames()
	check(pause_menu.get_node("%Title").text == "Settings"
		and settings.get_node("%LanguageLabel").text == "Language" and settings.get_node("%English").button_pressed,
		"Мова паузи оновлюється відразу")
	var fields: Control = settings.get_node("Fields")
	check(not settings.get_v_scroll_bar().visible and settings.get_global_rect().encloses(fields.get_global_rect())
		and panel.get_global_rect().size.y > pause_bounds.size.y and pause_menu.get_viewport_rect().encloses(panel.get_global_rect()),
		"Збільшені налаштування паузи вміщують усі поля й рамку без прокручування")
	check(card.get_node("Name").text == name_before, "Тексти фону очікують на продовження")
	escape()
	check(pause_menu.get_node("%OpenSettings").has_focus() and panel.get_global_rect().is_equal_approx(pause_bounds),
		"Повернення з налаштувань відновлює фокус і розмір меню паузи")
	escape()
	check(snapshot() == before and run.difficulty == "hardcore" and hud.selected == [0]
		and hud.hand.get_child(0) == card and card.button_pressed and card.has_focus(),
		"Зміна локалі не створила нові карти, не скинула вибір і фокус")
	check(GameRoot.preferences.audio_volume(&"SFX") == 60
		and is_equal_approx(AudioServer.get_bus_volume_db(effects_bus), base_db + linear_to_db(0.6)),
		"Після продовження ефекти зберігають новий рівень")
	GameRoot.set_audio_volume(&"SFX", 100)
	check(hud.title.text == "Opening Hand" and card.get_node("Name").text != name_before
		and card.tooltip_text.begins_with(card.get_node("Name").text)
		and card.tooltip_text.contains("Free swap")
		and card.get_node("MulliganPrice/Caption").text == "Free swap"
		and hud.mulligan_caption.text == "Replace 1\n0 HP" and hud.mulligan_confirm.accessibility_name == "Replace 1 0 HP",
		"Стартова рука, підказки і ціна заміни перекладені на місці")
	card.button_pressed = false
	hud.mulligan_confirm.pressed.emit()
	await wait_until(func(): return run.phase == P.PLAY and not battle.resolving)

func verify_exchange() -> void:
	var card := find_playable()
	check(card != null, "У стартовій руці є доступна карта")
	if card == null:
		return
	card.force_drag(card.drag_payload, Control.new())
	await frames()
	check(get_viewport().gui_is_dragging(), "Запущено перетягування карти")
	escape()
	check(not get_viewport().gui_is_dragging() and not hud.arena.get_node("DropHint").visible
		and run.battle.prepared.is_empty(), "Пауза скасовує лише незавершене перетягування")
	escape()
	card.pressed.emit()
	if hud.arena.staged.is_empty():
		check(false, "Карта полетіла на арену")
		return
	var staged: Button = hud.arena.staged[0]
	var flight: Tween = hud.arena.arrivals[staged]
	var position := staged.position
	var flight_time := flight.get_total_elapsed_time()
	var prepared := snapshot()
	escape()
	await get_tree().create_timer(0.15).timeout
	check(snapshot() == prepared and staged.position == position
		and flight.get_total_elapsed_time() == flight_time, "Політ підготовленої карти завмер")
	change_language("Ukrainian")
	escape()
	check(hud.arena.staged[0] == staged and staged.get_node("Name").text == ContentText.title("card", run.battle.prepared[0])
		and snapshot() == prepared, "Підготовлена карта лишилася на місці й переклалася")
	await wait_until(func(): return hud.arena.arrivals.is_empty())
	var finished := run.battle
	var count := finished.turn_history.size()
	hud.battle_actions.end_turn_button.pressed.emit()
	var enemy: Button = hud.arena.get_child(-1)
	var enemy_position := enemy.position
	escape()
	await get_tree().create_timer(0.15).timeout
	check(enemy.position == enemy_position and finished.turn_history.size() == count,
		"Протягом паузи зіткнення не завдає шкоди")
	escape()
	await wait_until(func(): return finished.turn_history.size() > count)
	var proxy: Control = hud.deck_motion.get_child(0)
	var proxy_position := proxy.position
	var after_contact := snapshot()
	escape()
	await get_tree().create_timer(0.12).timeout
	check(is_instance_valid(proxy) and proxy.position == proxy_position and snapshot() == after_contact,
		"Пауза після зіткнення зберігає рух до скиду та бойові числа")
	change_language("English")
	escape()
	check(proxy.position == proxy_position and RegEx.create_from_string("[A-Za-z]").search(proxy.get_node("Name").text) != null and snapshot() == after_contact,
		"Рухома копія карти переклалася без перебудови")
	await wait_until(func(): return not battle.resolving and run.phase != P.ROLL_INTENT)
	check(finished.turn_history.size() == count + 1, "Обмін завершився рівно один раз")
	await verify_journal(finished)

func verify_journal(finished: DungeonBattle) -> void:
	var journal: Control = hud.journal
	for i in range(2, 42):
		var record := DungeonBattle.TurnResult.new()
		record.number = i
		record.enemy_hp_lost = 2
		finished.turn_history.append(record)
	journal.button.pressed.emit()
	await frames()
	var area := get_viewport().get_visible_rect()
	var rect: Rect2 = journal.panel.get_global_rect()
	check(rect.get_center().is_equal_approx(area.get_center())
		and rect.size.is_equal_approx(area.size * Vector2(0.62, 0.5)), "Журнал центровано у 62% × 50% сцени")
	var first_row: Control = journal.panel.rows.get_child(0)
	click(first_row.get_node("Toggle"))
	await frames()
	var scroll: VScrollBar = journal.panel.scroll.get_v_scroll_bar()
	scroll.value = scroll.max_value * 0.25
	var prior_scroll := scroll.value
	var close: Button = journal.panel.get_node("Column/Header/Close")
	close.grab_focus()
	escape()
	await frames()
	escape()
	check(journal.panel.visible and scroll.value == prior_scroll and prior_scroll > 0.0 and close.has_focus()
		and first_row.get_node("Detail").visible,
		"Пауза поверх журналу відновлює прокрутку й фокус")
	close.pressed.emit()
	check(not journal.panel.visible, "Кнопка закриття ховає журнал")

func verify_decisions() -> void:
	run.route[run.room] = {"kind": "event", "id": "bone_altar", "risky": false}
	run.phase = P.EVENT
	battle.refresh()
	await frames()
	var popup: Control = hud.decision_popup
	var event_choice: Button = popup.event_choices.get_child(0)
	event_choice.grab_focus()
	click(shell.pause_access.button)
	check(pause_menu.visible and popup.visible and not event_choice.has_focus(), "Пауза відкрилась над модальною подією")
	var before := snapshot()
	click(event_choice)
	check(snapshot() == before, "Клік під паузою не приймає подію")
	change_language("Ukrainian")
	escape()
	check(event_choice.has_focus() and popup.event_choices.get_child(0) == event_choice
		and popup.heading.text == "Кістяний Вівтар", "Та сама подія відновилася українською")
	run.reward_ids.assign(["purified_vow", "endurance_mark", "blade"])
	run.reward_source = "battle"
	run.phase = P.REWARD
	battle.refresh()
	await frames()
	var reward: Button = popup.rewards.get_child(0).get_child(0)
	check(popup.has_focus(), "Нагорода має нейтральний початковий фокус")
	click(shell.pause_access.button)
	check(pause_menu.visible and popup.rewards.visible, "Пауза відкрилась над нагородою")
	escape()
	check(popup.has_focus() and popup.rewards.get_child(0).get_child(0) == reward, "Відновився нейтральний фокус тієї самої нагороди")
	reward.pressed.emit()
	if not await wait_until(func(): return popup.reward_result.is_visible_in_tree()):
		return
	before = snapshot()
	escape()
	escape()
	check(run.phase == P.REWARD and popup.reward_ok.has_focus() and popup.reward_name.text == "Очищений Обіт"
		and snapshot() == before, "Після паузи обрана нагорода й кнопка підтвердження залишаються доступними")
	popup.reward_ok.pressed.emit()
	if run.phase != P.TARGET:
		check(false, "Відкрився вибір карти")
		return
	var target: Button = popup.target_grid.get_child(0)
	target.button_pressed = true
	target.grab_focus()
	before = snapshot()
	escape()
	change_language("English")
	escape()
	check(popup.visible and popup.selected == [0] and popup.target_grid.get_child(0) == target
		and target.has_focus() and popup.confirm.text == "Remove Selected · −3 HP" and snapshot() == before,
		"Вибір видалення карти, фокус і стан збережені після перекладу")

func verify_transitions() -> void:
	shell.open_pause()
	var old_battle := battle
	var before := snapshot()
	var expected := {
		"%NewGame": ["Restart?", "Restart"],
		"%ReturnToMenu": ["Return to the main menu?", "Main Menu"],
		"%QuitGame": ["Quit the game?", "Quit Game"],
	}
	var viewport := get_viewport().get_visible_rect()
	var frame: Control = pause_menu.get_node("Frame")
	for name: String in expected:
		var opener: Button = pause_menu.get_node(name)
		opener.pressed.emit()
		await frames()
		var box: Rect2 = pause_menu.confirmation.get_global_rect()
		var warning: Label = pause_menu.get_node("%Warning")
		var title: Label = pause_menu.get_node("%ConfirmTitle")
		var cancel: Button = pause_menu.cancel
		var confirm: Button = pause_menu.confirm
		check(pause_menu.confirmation.visible and not frame.visible and cancel.has_focus()
			and title.text == expected[name][0] and confirm.text == expected[name][1]
			and warning.text == "Progress will be lost." and shell.battle == old_battle,
			"Підтвердження називає дію, попереджає про прогрес і фокусує скасування · " + name)
		check(box.size.is_equal_approx(Vector2(468, 180)) and box.get_center().is_equal_approx(viewport.get_center())
			and box.encloses(title.get_global_rect()) and box.encloses(warning.get_global_rect())
			and box.encloses(cancel.get_global_rect()) and box.encloses(confirm.get_global_rect())
			and cancel.get_node_or_null(cancel.focus_neighbor_right) == confirm,
			"Компактна рамка вміщує попередження та обидві кнопки · " + name)
		escape()
		check(frame.visible and opener.has_focus() and snapshot() == before and get_tree().paused,
			"Скасування зберігає забіг і повертає фокус · " + name)
	pause_menu.get_node("%NewGame").pressed.emit()
	pause_menu.confirm.pressed.emit()
	check(shell.intro != null and shell.battle == old_battle and snapshot() == before
		and get_tree().paused and not pause_menu.visible,
		"Вступ зберігає попередній забіг на паузі")
	escape()
	check(shell.intro != null and shell.battle == old_battle and snapshot() == before
		and get_tree().paused, "Esc під час вступу не відновлює попередній забіг")
	GameRoot.ready_to_play = false
	await confirm_intro()
	GameRoot.ready_to_play = true
	check(shell.intro == null and pause_menu.get_node("%StartError").is_visible_in_tree() and shell.battle == old_battle
		and snapshot() == before and get_tree().paused, "Відхилений старт зберігає старий забіг і паузу")
	pause_menu.get_node("%NewGame").pressed.emit()
	pause_menu.confirm.pressed.emit()
	check(shell.intro != null and shell.battle == old_battle and snapshot() == before
		and get_tree().paused, "Вступ зберігає попередній забіг до підтвердження")
	await confirm_intro()
	var replacement: Node = shell.battle
	pause_menu.confirm.pressed.emit()
	check(replacement != null and replacement != old_battle and shell.battle == replacement and not get_tree().paused
		and replacement.run.difficulty == "hardcore",
		"Перезапуск з паузи створює один забіг Hardcore")
	if replacement == null:
		return
	shell.open_pause()
	pause_menu.get_node("%ReturnToMenu").pressed.emit()
	pause_menu.confirm.pressed.emit()
	check(shell.battle == null and shell.menu.visible and not get_tree().paused, "Підтвердження повертає до головного меню")
	await start_new_game()
	if shell.battle == null:
		check(false, "Повторний вибір після повернення запускає забіг")
		return
	shell.battle.enemy_intro.continue_button.pressed.emit()
	shell.battle.run.phase = P.WON
	shell.battle.refresh()
	shell.open_pause()
	pause_menu.get_node("%ReturnToMenu").pressed.emit()
	check(shell.battle == null and shell.menu.visible and not get_tree().paused, "Із підсумку можна повернутися одразу")

func start_new_game() -> void:
	shell.menu.get_node("%NewGame").pressed.emit()
	var selection: CharacterSelection = shell.character_selection
	selection.start_button.pressed.emit()
	await get_tree().create_timer(selection.transition_seconds + 0.05).timeout
	await confirm_intro()

func confirm_intro() -> void:
	if shell.intro != null:
		shell.intro.fade_out_seconds = 0.0
		shell.intro.continue_button.pressed.emit()
	await frames()

func change_language(button_name: String) -> void:
	pause_menu.get_node("%OpenSettings").pressed.emit()
	pause_menu.settings.get_node("%" + button_name).pressed.emit()
	escape()

func snapshot() -> Array:
	return [run.phase, run.revision, run.rng.state, run.face, run.hero.hp, run.hero.energy,
		run.cards.duplicate(), run.reward_ids.duplicate(), run.battle.deck.hand.duplicate(),
		run.battle.deck.draw_pile.duplicate(), run.battle.prepared.duplicate(), run.battle.intent.duplicate()]

func find_playable() -> Button:
	for card: Button in hud.hand.get_children():
		if not card.disabled:
			return card
	return null

func click(control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		get_viewport().push_input(event, true)

func escape() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.pressed = pressed
		get_viewport().push_input(event)

func frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

func wait_until(condition: Callable) -> bool:
	var deadline := get_tree().create_timer(5.0)
	while not condition.call() and deadline.time_left > 0.0:
		await get_tree().process_frame
	if condition.call():
		return true
	check(false, "Стан не настав після відновлення")
	return false

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
