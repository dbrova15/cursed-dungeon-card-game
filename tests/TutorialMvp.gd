extends Node

const SHELL := preload("res://game/bootstrap/GameShell.tscn")
const GUIDE := preload("res://game/ui/TutorialGuide.gd")
const Phase := DungeonRun.Phase

var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	verify_opening_replacements()
	verify_guard_survival()
	verify_low_health_wave()
	verify_route("drink", true)
	verify_route("detour", false)
	await verify_ui()
	print("Навчання · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_low_health_wave() -> void:
	var run := TutorialRun.new()
	if not check(run.start(71, "hardcore"), "Запустився сценарій з мінімальним здоров’ям"):
		return
	run.finish_roll(run.roll_id)
	check(run.command("keep", [0, 1, 2, 3, 4], run.revision), "Можна витратити HP на повну заміну")
	for exchange in 3:
		check(run.command("end", null, run.revision), "Хід зі Сторожем можна завершити без карт")
		if exchange < 2:
			run.finish_roll(run.roll_id)
	check(run.hero.hp == 5 and run.command("tutorial_next", null, run.revision)
		and run.command("event", "detour", run.revision) and run.hero.hp == 5,
		"Оминути Струмок можна з п’ятьма HP")
	run.finish_roll(run.roll_id)
	check(run.hero.hp == 10 and run.command("end", null, run.revision)
		and run.hero.hp == 1 and run.showing_blight_hand(),
		"Навіть після найбільших втрат герой переживає Хвилю та бачить Скверну")

func verify_opening_replacements() -> void:
	var opening := ["defend", "strike", "defend", "lunge", "guarded_step"]
	var replacements := ["strike", "defend", "guarded_step", "lunge", "vow"]
	for mask in range(1 << opening.size()):
		var selected: Array[int] = []
		var kept: Array[String] = []
		for index in opening.size():
			if mask & (1 << index):
				selected.append(index)
			else:
				kept.append(opening[index])
		var expected := kept + replacements.slice(0, selected.size())
		for seed_value in [0, 71]:
			var run := TutorialRun.new()
			if not check(run.start(seed_value, "hardcore"), "Запустилося навчання для заміни"):
				continue
			run.finish_roll(run.roll_id)
			check(run.battle.deck.hand == opening, "Роздача однакова для різних seed")
			check(run.command("keep", selected, run.revision) and run.battle.deck.hand == expected
				and run.battle.deck.total_cards() == run.cards.size()
				and GUIDE.hand_step(run) == PackedStringArray(["tutorial.guard", "defend"]),
				"Детермінована заміна й підказка Захисту · набір %d, seed %d" % [mask, seed_value])

func verify_guard_survival() -> void:
	var run := TutorialRun.new()
	if not check(run.start(9, "hardcore"), "Запустився сценарій із ранніми атаками"):
		return
	run.finish_roll(run.roll_id)
	check(run.command("keep", [0], run.revision) and prepare(run, "strike")
		and prepare(run, "strike") and prepare(run, "lunge"), "На першому ході підготовлено три атаки")
	check(run.command("end", null, run.revision), "Завершено перший наступ")
	run.finish_roll(run.roll_id)
	check(prepare(run, "vow") and prepare(run, "strike") and prepare(run, "strike")
		and run.command("end", null, run.revision) and run.phase == Phase.ROLL_INTENT,
		"Після двох сильних ходів Сторож доживає до уроку про підготовку")
	run.finish_roll(run.roll_id)
	check(run.battle.round_number == 3 and run.battle.hp == 8
		and run.battle.deck.hand == ["lunge", "lab_interrupting_strike", "defend", "strike", "guarded_step"],
		"Третій хід отримує ту саму руку після агресивної гри")

func verify_route(choice: String, block_wave: bool) -> void:
	var run := TutorialRun.new()
	if not check(run.start(71, "hardcore"), "Навчальний маршрут завантажився"):
		return
	check(run.route.size() == 3 and run.battle.enemy.id == "enemy_rotting_guard"
		and run.face == 1 and run.hero.hp == 32, "Перший намір Сторожа зафіксовано")
	run.finish_roll(run.roll_id - 1)
	check(run.phase == Phase.ROLL_INTENT and run.battle.deck.hand.is_empty(), "Старий кидок не роздає карти")
	run.finish_roll(run.roll_id)
	check(run.phase == Phase.MULLIGAN and run.battle.deck.hand.size() == 5, "Стартова рука на п’ять карт")
	check(run.command("keep", [1], run.revision) and run.hero.hp == 32, "Доступна безкоштовна заміна")
	check(prepare(run, "defend") and prepare(run, "strike") and run.hero.energy == 1,
		"Захист і атака коштують по одній енергії")
	check(prepare(run, "defend") and run.battle.prepared.size() == 3 and run.hero.energy == 0,
		"За три енергії можна підготувати три карти по одній")
	check(not prepare(run, "guarded_step") and run.command("undo", 2, run.revision),
		"Четверта карта потребує енергії, третю можна повернути")
	check(run.command("end", null, run.revision) and run.phase == Phase.ROLL_INTENT and run.face == 4,
		"Після першого обміну відкривається другий намір")
	check(run.hero.hp == 30 and run.battle.hp == 34, "Захист поглинає 5 із 7 шкоди")
	run.finish_roll(run.roll_id)
	check(run.battle.round_number == 2 and run.hero.energy == 3
		and run.battle.deck.hand == ["vow", "strike", "defend", "strike", "guarded_step"],
		"Другий хід завжди роздає Обітницю й атаки")
	check(prepare(run, "strike") and prepare(run, "vow"), "Можна підготувати атаку першою")
	var wrong_order := BattlePreview.calculate(run.battle)
	check(wrong_order.result.enemy_hp_lost == 6 and wrong_order.result.unused_empower == 3,
		"Обітниця після атаки лишає бонус невитраченим")
	check(run.command("undo", 0, run.revision) and prepare(run, "strike")
		and BattlePreview.calculate(run.battle).result.enemy_hp_lost == 9, "Зміна порядку дає +3 шкоди")
	check(run.command("end", null, run.revision) and run.phase == Phase.ROLL_INTENT
		and run.battle.block == 6 and run.battle.prepared_bonus().damage == 4,
		"Бойова стійка залишає 6 блоку й готує +4 шкоди")
	run.finish_roll(run.roll_id)
	check(run.battle.deck.hand == ["lunge", "lab_interrupting_strike", "defend", "strike", "guarded_step"]
		and run.battle.incoming_damage() == 11, "Третя рука й посилена атака визначені сценарієм")
	check(prepare(run, "lab_interrupting_strike"), "Можна підготувати Зрив замаху першим")
	var through_block := BattlePreview.calculate(run.battle, [], true)
	check(through_block.result.card_effects[0].disrupted and through_block.result.enemy_hp_lost == 0,
		"Зрив скасовує підготовку, навіть якщо всі 5 шкоди поглинув блок")
	check(run.command("undo", 0, run.revision) and prepare(run, "lunge"),
		"Можна відновити підготовку карт з Випаду")
	var lunge_forecast := BattlePreview.calculate(run.battle, [], true)
	check(lunge_forecast.result.attacks[0].vs_block == 3 and lunge_forecast.result.enemy_hp_lost == 2
		and EnemyIntent.total_damage(lunge_forecast.result.response) == 11,
		"Випад дає 8 проти 6 блоку, атака Сторожа ще посилена")
	check(prepare(run, "lab_interrupting_strike") and prepare(run, "defend"),
		"Зрив замаху й Захист можна додати після Випаду")
	var disrupted := BattlePreview.calculate(run.battle, [], true)
	check(EnemyIntent.total_damage(disrupted.result.response) == 7
		and disrupted.result.card_effects[1].disrupted and run.battle.incoming_damage() == 11,
		"Прогноз показує 7 замість 11 і зберігає живий стан до кінця ходу")
	check(run.command("end", null, run.revision) and run.phase == Phase.TUTORIAL_CONTINUE
		and run.battle.hp > 0 and run.battle.turn_history.size() == 3 and run.reward_ids.is_empty()
		and run.battle.prepared_bonus().is_empty() and run.hero.hp == 30,
		"Фактичний зрив збігається з прогнозом, урок переходить далі зі Сторожем живим")
	check(not run.command("tutorial_next", null, run.revision - 1), "Далі ігнорує застарілу дію")
	check(run.command("tutorial_next", null, run.revision) and run.phase == Phase.EVENT
		and run.current_room().id == "dim_stream" and run.event_choice_ids().size() == 2,
		"Тьмяний Струмок відкриває два штатні варіанти")
	var drink := choice == "drink"
	check(run.command("event", choice, run.revision) and run.battle.enemy.id == "enemy_catacomb_whisper"
		and run.stream_result == (Vector2i(2, 1) if drink else Vector2i.ZERO)
		and run.hero.hp == (32 if drink else 30), "Наслідок Струмка застосовано · " + choice)
	run.finish_roll(run.roll_id)
	var wave_hand := ["defend", "strike", "lunge", "strike", "corruption" if drink else "lunge"]
	check(run.battle.intent_slot == 2 and run.phase == Phase.PLAY and run.battle.deck.hand == wave_hand,
		"Рука проти Хвилі має один Захист за обох рішень біля Струмка")
	if block_wave:
		check(prepare(run, "defend"), "Єдиний Захист частково поглинає Хвилю")
	var blight_before := run.cards.count("corruption")
	check(run.command("end", null, run.revision) and run.showing_blight_hand() and not run.is_complete()
		and run.battle.turn_history.size() == 1 and run.battle.hp > 0,
		"Після одного обміну із Шепотом відкривається показ руки")
	var result := run.battle.turn_history.back() as DungeonBattle.TurnResult
	check(result.hero_hp_lost == (4 if block_wave else 9)
		and result.enemy_action_corruption_gained == 1 and run.cards.count("corruption") == blight_before + 1,
		"Хвиля додає справжню Скверну до колоди за обох рішень біля Струмка")
	check(run.battle.deck.hand == ["defend", "strike", "lunge", "vow", "corruption"]
		and run.battle.deck.total_cards() == run.cards.size() and not prepare(run, "corruption")
		and not run.command("end", null, run.revision), "Показ руки має п’ять карт і зберігає стан колоди")
	check(run.command("tutorial_next", null, run.revision) and run.is_complete()
		and run.battle.deck.hand.is_empty() and run.battle.turn_history.size() == 1
		and run.battle.deck.total_cards() == run.cards.size(), "Далі прибирає руку й відкриває підсумок без нового обміну")
	check(not run.command("end", null, run.revision) and not run.command("tutorial_next", null, run.revision),
		"Завершене навчання не обробляє ще один обмін чи кімнату")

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
	check(screen.enemy_intro.visible and not guide.visible
		and intro_tip.is_visible_in_tree() and intro_tip.text.begins_with("Підказка:")
		and intro_tip.get_theme_color("font_color") != intro.get_theme_color("font_color"),
		"Представлення ворога має окрему підказку з кольоровим підписом")
	await land(screen)
	var spotlight = hud.tutorial_spotlight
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
	hud.hand.get_child(0).pressed.emit()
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
	check(hud.ending_menu.text == "Continue" and hud.ending_menu.has_focus(),
		"Далі отримує фокус після третього ходу")
	check(not spotlight.visible and hud.get_node("EndingShade").visible, "Перехід використовує одне затемнення")
	check(not guide.visible and hud.ending_story.is_visible_in_tree()
		and hud.ending_story.text.contains("Dim Stream"),
		"Пояснення Струмка показано у вікні переходу")
	hud.ending_menu.pressed.emit()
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
	await land(screen)
	check(guide.info.text.contains("Rot Wave") and guide.info.text.contains(ContentText.title("card", "defend"))
		and not hud.next_turn_preview.visible,
		"На фінальному ході є пояснення Хвилі")
	check(spotlight.visible and hud.intent_card in spotlight.targets
		and hud.hand.get_child(0) in spotlight.targets and hud.hand.get_child(1) not in spotlight.targets
		and hud.battle_actions.end_turn_button in spotlight.targets, "Підсвічено намір, Захист і Кінець ходу")
	hud.hand.get_child(0).pressed.emit()
	check(hud.tutorial_effects.exchange == null and not hud.tutorial_effects.visible,
		"Прототип не активується проти Катакомбного Шепоту")
	await end_turn(screen)
	var blight_card: Button = hud.hand.get_child(4) as Button
	var blight_meter: Control = hud.hero_statuses.get_node("Content/Row/Metrics").get_child(1)
	check(hud.ending_result.text == "Blight in your hand" and hud.ending_menu.text == "Continue"
		and hud.ending_story.text.contains("four of the five") and hud.ending_menu.has_focus(),
		"Показ руки пояснює втрату одного бойового слоту")
	check(spotlight.visible and blight_card in spotlight.targets and blight_meter in spotlight.targets
		and blight_card.focus_mode == Control.FOCUS_NONE and blight_card.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"Підсвічено карту й лічильник без можливості ще одного розіграшу")
	hud.ending_menu.pressed.emit()
	check(hud.ending_menu.text == "Main Menu" and hud.ending_menu.has_focus()
		and hud.ending_story.text.contains("Blight +1") and hud.hand.get_child_count() == 0,
		"Після показу фінал показує наслідок і кнопку повернення до меню")
	await get_tree().process_frame
	var ending_story: Label = hud.ending_story
	var paragraphs := ending_story.text.split("\n\n")
	check(not guide.visible and paragraphs.size() == 2 and paragraphs[-1].contains("main menu")
		and ending_story.get_visible_line_count() == ending_story.get_line_count()
		and ending_story.get_global_rect().end.y < hud.ending_menu.get_global_rect().position.y,
		"Фінальне пояснення вміщується окремим абзацом перед кнопкою")
	hud.ending_menu.pressed.emit()
	check(shell.battle == null and shell.intro == null and shell.menu.visible and menu.has_focus(),
		"Фінальна кнопка повертає до головного меню та відновлює фокус")
	menu.pressed.emit()
	var before_restart: RunScreen = shell.battle
	shell.open_pause()
	shell.do_pause_transition(&"restart")
	check(shell.battle != null and shell.battle != before_restart and shell.battle.run is TutorialRun
		and shell.battle.run.room == 0 and not get_tree().paused, "Перезапуск із паузи повторює навчання")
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

func prepare(run: TutorialRun, id: String) -> bool:
	return run.command("card", run.battle.deck.hand.find(id), run.revision)

func click_at(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	get_viewport().push_input(motion, true)
	var click := InputEventMouseButton.new()
	click.position = position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	get_viewport().push_input(click, true)
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	get_viewport().push_input(release, true)

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok
