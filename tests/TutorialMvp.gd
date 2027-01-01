extends Node

const SHELL := preload("res://game/bootstrap/GameShell.tscn")
const Routes := preload("res://tests/maze/TutorialMazeRoutes.gd")
const BoardView := preload("res://game/board/Board.gd")
const GuardEffects := preload("res://game/ui/TutorialCombatEffects.gd")
const WaveEffects := preload("res://game/ui/RotWaveEffects.gd")
const ConclusionEffects := preload("res://game/ui/BattleConclusionEffects.gd")
const Phase := DungeonRun.Phase
const GUARD := "r_1_0"
const DIARY := "r_2_0"
const ENTRANCE := "r_0_0"
const SECOND_EVENT_ROOM := "r_2_1"
const WHISPER := "r_1_1"

var checks := 0
var failures := 0
var captures := ""
var effects_enabled := true

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	for argument: String in args:
		if argument == "--without-effects":
			effects_enabled = false
		else:
			captures = argument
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
	if check(screen != null and screen.run is TutorialRun, "Кнопка запускає навчання"):
		await verify_playthrough(shell, screen)
		if shell.character_selection.visible:
			shell.close_character_selection()
			check(shell.launch_tutorial(), "Навчання повторно відкривається з меню")
			var retry: RunScreen = shell.battle
			if check(retry != null and not retry.run.lessons.seen(TutorialRun.Lessons.COMBAT_INTRO),
				"Нове проходження очищає пам’ять пояснень"):
				var model := Routes.new(check)
				var run := model.at_fork(retry.run)
				if check(run != null and model.win_whisper(run) and model.enter_room(run, SECOND_EVENT_ROOM, 5)
					and model.read_diary(run) and model.confirm_offering(run, DIARY)
					and model.enter_room(run, GUARD, 2) and model.enter_room(run, ENTRANCE),
					"Другий маршрут дістається підсумку"):
					retry.refresh()
					retry.hud.ending_menu.pressed.emit()
					check(shell.battle == null and shell.menu.visible, "Головне меню на фіналі повертає до меню")
		await verify_loss_screen(shell)
		await verify_whisper_without_defense(shell)
	if shell.battle != null:
		shell.return_to_menu()
	shell.menu_music.stop()
	shell.menu_click.stop()
	shell.queue_free()
	Localization.apply_locale(initial_locale)
	await get_tree().create_timer(0.25).timeout

func verify_playthrough(shell: Node, screen: RunScreen) -> void:
	var run := screen.run
	var hud = screen.hud
	for effect in [hud.tutorial_effects, hud.guardian_reference, hud.guardian_oath_effects,
		hud.rot_wave_effects, hud.enemy_sequence_effects, hud.battle_conclusion_effects]:
		effect.enabled = effects_enabled
	var map = screen.maze_map
	check(map.visible and not hud.is_visible_in_tree() and map.progress.text.contains("0/3")
		and get_viewport().gui_get_focus_owner() == null and not run.record_history,
		"Навчання відкриває карту без початкового фокусу")
	var sign = map.buttons[GUARD].get_node("Nervat")
	var guide_sign: TextureRect = map.get_node("%GuideNervat")
	check(guide_sign.is_visible_in_tree() and guide_sign.texture == sign.texture
		and guide_sign.material == sign.material, "Вступ показує той самий знак Нервата, що й карта")
	check(map.buttons[ENTRANCE].get_node("CurrentPosition").visible
		and not map.buttons[GUARD].get_node("CurrentPosition").visible,
		"На початку жетон з’являється лише в поточній кімнаті")
	await capture_localized(screen, "entry")
	if not await verify_dice_lesson(shell, screen):
		return
	check(screen.enemy_intro.visible and not screen.enemy_intro.auto_dismiss and screen.enemy_intro.timer.is_stopped()
		and get_viewport().gui_get_focus_owner() == null, "Сторож чекає ручного підтвердження без фокуса")
	await capture_localized(screen, "guard-intro")
	await land(screen)
	if not check(run.phase == Phase.PLAY and run.battle.hp == 18 and run.battle.enemy.hp == 28,
		"Рука Сторожа відкривається без заміни, ворог має 18/28"):
		return
	await verify_guard_hints(screen)
	await capture_localized(screen, "guard")
	if not check(hud.tutorial_card != null, "Захист у руці підсвічено"):
		return
	click_at(hud.tutorial_card.get_global_rect().get_center())
	await get_tree().process_frame
	check("defend" in run.battle.prepared and not hud.tutorial_hand_hint.visible
		and not hud.tutorial_intent_hint.visible, "Клік готує Захист і прибирає обидві підказки")
	await play_ui_turn(screen, ["strike", "strike"], &"tutorial.resolve")
	var guard_effect: GuardEffects = hud.tutorial_effects
	check(not guard_effect.visible and guard_effect.stage == GuardEffects.Stage.IDLE
		and guard_effect.exchange == null and guard_effect.intent == null,
		"Після зіткнення й скиду ефект Сторожа звільняє намір і результат обміну")
	check(screen.battle_prompt.visible and screen.displayed_roll != run.roll_id,
		"Пояснення повторного кидка видно до руху кубика")
	await capture_localized(screen, "repeatable-combat-roll")
	await land(screen)
	await play_ui_turn(screen, ["vow", "strike", "strike"], &"tutorial.resolve_vow")
	if not await verify_and_claim_reward(screen, "guard-reward"):
		return

	Localization.apply_locale("en")
	if not await visit_from_map(screen, DIARY, 5):
		return
	var diary_choices: VBoxContainer = hud.decision_popup.event_choices
	if not check(run.current_room().id == TutorialRun.Lessons.DIARY
		and hud.decision_popup.get_node("%EventFaces").visible and diary_choices.is_visible_in_tree()
		and diary_choices.get_child_count() == 2
		and get_viewport().gui_get_focus_owner() == null, "Щоденник першим показує дві дії й грані"):
		return
	var read_button: Button = diary_choices.get_child(0)
	var leave_button: Button = diary_choices.get_child(1)
	check(not read_button.disabled and not leave_button.disabled
		and read_button.text.contains(ContentText.choice(TutorialRun.Lessons.DIARY, "read"))
		and leave_button.text.contains(ContentText.choice(TutorialRun.Lessons.DIARY, "leave")),
		"Щоденник можна прочитати або залишити без початкової Скверни")
	await capture_localized(screen, "diary")
	var before_reading := run.cards.count(RunChoices.CORRUPTION)
	read_button.pressed.emit()
	var diary := Registry.get_event(TutorialRun.Lessons.DIARY)
	check(run.reward_source == "diary"
		and run.cards.count(RunChoices.CORRUPTION) == before_reading + RunChoices.corruption(diary.choices.read.effects, run.difficulty),
		"Прочитати застосовує наслідки Щоденника")
	if not await verify_and_claim_reward(screen, "diary-reward"):
		return
	if not await visit_from_map(screen, SECOND_EVENT_ROOM, 6):
		return
	var cards_before := run.cards.duplicate()
	var risk_hint: Label = hud.decision_popup.event_tutorial_hint
	var summary: Label = hud.decision_popup.forced_event_summary
	check(run.current_room().id == TutorialRun.Lessons.OFFERING
		and risk_hint.is_visible_in_tree() and risk_hint.text == Localization.text("tutorial.risky_event_choice", {"face": 6})
		and summary.is_visible_in_tree() and summary.text.contains(Localization.text("choice.none"))
		and hud.decision_popup.event_description.text == ContentText.field("event", TutorialRun.Lessons.OFFERING, "description")
		and hud.decision_popup.forced_event_ok.is_visible_in_tree()
		and not hud.decision_popup.event_choices.visible, "Підношення показує обов’язковий огляд без наслідків")
	await capture_localized(screen, "fresh-offering")
	hud.decision_popup.forced_event_ok.pressed.emit()
	check(map.visible and map.progress.text.contains("2/3") and run.cards == cards_before,
		"Підтвердження підношення показує 2/3 і зберігає колоду")
	if not await visit_from_map(screen, WHISPER, 3):
		return
	await capture_localized(screen, "whisper-intro")
	await land(screen)
	if not check(run.phase == Phase.MULLIGAN and run.battle.hp == 19 and run.battle.enemy.hp == 25
		and run.hero.energy == run.hero.energy_max and run.battle.event_energy(2) == 0,
		"Шепіт пропонує заміну зі звичайною енергією"):
		return
	check(run.lessons.seen(run.lessons.WAVE_SYMBOL) and run.lessons.seen(run.lessons.LUNGE_SYMBOL)
		and hud.tutorial_message.is_visible_in_tree(), "Заміна карт з’являється після обох пояснень Шепоту")
	await capture_localized(screen, "mulligan")
	hud.mulligan_confirm.pressed.emit()
	await wait_until(func(): return not screen.resolving)
	await capture_localized(screen, "whisper")
	var defense_index := run.battle.deck.hand.find("defend")
	if not check(defense_index >= 0, "Після заміни залишився Захист"):
		return
	hud.hand.get_child(defense_index).pressed.emit()
	check(hud.tutorial_hint == &"tutorial.wave_play" and not hud.tutorial_spotlight.visible,
		"Після Захисту підказка пропонує підготувати решту карт")
	await play_ui_turn(screen, ["strike", "lunge"], &"tutorial.wave_end")
	check(run.battle.turn_history.back().enemy_action_corruption_gained == 1,
		"Частковий блок пропускає одну Скверну від Шепоту")
	await land(screen)
	await play_ui_turn(screen, ["strike", "strike"])
	if not await verify_and_claim_reward(screen, "whisper-reward") or not await verify_revisit_ui(shell, screen):
		return
	click_at(map.buttons[ENTRANCE].get_global_rect().get_center())
	click_at(map.confirm_button.get_global_rect().get_center())
	check(run.is_complete() and hud.ending_start.visible and hud.ending_menu.visible
		and hud.ending_story.text.split("\n").size() == 3
		and get_viewport().gui_get_focus_owner() == null, "Фінал має три рядки й дві дії без початкового фокуса")
	await capture_localized(screen, "complete")
	hud.ending_start.pressed.emit()
	check(shell.battle == null and shell.character_selection.visible and not shell.menu.visible,
		"Почати гру відкриває штатний вибір персонажа")

func verify_loss_screen(shell: Node) -> void:
	if not check(shell.launch_tutorial(), "Новий сценарій відкривається для перевірки поразки"):
		return
	var screen: RunScreen = shell.battle
	var run := screen.run
	run.hero.hp = 2
	screen._on_action("move", GUARD, run.revision)
	screen._on_room_landed(run.roll_id)
	screen.room_reveal.result_continue.pressed.emit()
	await land(screen, false)
	await play_ui_turn(screen, ["defend"])
	check(run.phase == Phase.TUTORIAL_CONTINUE and not run.is_complete() and get_viewport().gui_get_focus_owner() == null
		and screen.hud.ending_story.text.contains("5") and not screen.hud.ending_start.visible,
		"Поразка пояснює частковий блок і лишає дію повтору без фокуса")
	await capture_localized(screen, "retry")
	screen.hud.ending_menu.pressed.emit()
	check(run.phase == Phase.ROLL_INTENT and run.hero.hp == 2 and run.battle.hp == 18,
		"Кнопка повтору відновлює початковий стан")

func verify_whisper_without_defense(shell: Node) -> void:
	if not check(shell.launch_tutorial(), "Навчання відкривається для заміни захисних карт"):
		return
	var screen: RunScreen = shell.battle
	var hud = screen.hud
	hud.rot_wave_effects.enabled = effects_enabled
	var model := Routes.new(check)
	var run := model.at_fork(screen.run)
	if not check(run != null and model.enter_room(run, WHISPER, 3), "Шепіт доступний після Сторожа"):
		return
	screen.refresh()
	await land(screen, false)
	if not check(run.phase == Phase.MULLIGAN, "Шепіт дозволяє замінити початкові карти"):
		return
	for id: String in ["defend", "vow"]:
		var index := run.battle.deck.hand.find(id)
		if not check(index >= 0, "Можна замінити карту з блоком · " + id):
			return
		var card: Button = hud.hand.get_child(index)
		click_at(card.get_global_rect().get_center())
	hud.mulligan_confirm.pressed.emit()
	await wait_until(func(): return not screen.resolving)
	var button: Button = hud.battle_actions.end_turn_button
	var hint: TutorialHintPanel = hud.tutorial_end_turn_hint
	var first_card: Button = hud.hand.get_child(0)
	if not check(run.phase == Phase.PLAY and "defend" not in run.battle.deck.hand and "vow" not in run.battle.deck.hand
		and hud.tutorial_hint == &"tutorial.wave_play" and hint.is_visible_in_tree()
		and not hud.tutorial_spotlight.visible and hud.tutorial_card == null
		and not first_card.disabled and not button.disabled and hint.inline_icon == button.icon,
		"Рука без блоку отримує підказку без затемнення і з двома доступними діями"):
		return
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		hud.relocalize_battle()
		await get_tree().process_frame
		check(hint.info.get_parsed_text() == Localization.text("tutorial.wave_play").replace(TutorialHintPanel.INLINE_ICON, " ")
			and hint.info.get_content_height() <= hint.info.size.y,
			"Уся підказка з вибором повністю видима · " + locale)
	Localization.apply_locale("uk")
	hud.relocalize_battle()
	await capture_localized(screen, "whisper-no-defense")
	click_at(button.get_global_rect().get_center())
	check(await wait_until(func() -> bool: return not screen.resolving) and not hint.visible
		and run.phase == Phase.ROLL_INTENT and run.battle.turn_history.back().attacks.is_empty(),
		"Кінець ходу доступний без підготовлених карт")

func play_ui_turn(screen: RunScreen, ids: Array, end_hint := &"") -> void:
	for id: String in ids:
		var index := screen.run.battle.deck.hand.find(id)
		if not check(index >= 0, "Доступна карта · " + id):
			return
		screen.hud.hand.get_child(index).pressed.emit()
	if end_hint.is_empty():
		await end_turn(screen)
	else:
		await verify_end_turn_hint(screen, end_hint)

func verify_guard_hints(screen: RunScreen) -> void:
	var hud = screen.hud
	var intent_hint: TutorialHintPanel = hud.tutorial_intent_hint
	var hand_hint: TutorialHintPanel = hud.tutorial_hand_hint
	check(intent_hint.is_visible_in_tree() and hand_hint.is_visible_in_tree()
		and not hud.tutorial_message.visible, "Перший Захист має дві окремі підказки")
	check(intent_hint.order_badge.is_visible_in_tree() and intent_hint.order_badge.text == "1"
		and hand_hint.order_badge.is_visible_in_tree() and hand_hint.order_badge.text == "2",
		"Нумерація веде від наміру до Захисту")
	var intent_bounds: Rect2 = intent_hint.get_global_rect()
	var hand_bounds: Rect2 = hand_hint.get_global_rect()
	var forecast: Control = hud.get_node("TurnForecast")
	check(intent_bounds.end.x < hud.intent_card.get_global_rect().position.x
		and hand_bounds.end.y < forecast.get_global_rect().position.y
		and not intent_bounds.intersects(hand_bounds)
		and get_viewport().get_visible_rect().encloses(intent_bounds)
		and get_viewport().get_visible_rect().encloses(hand_bounds),
		"Підказки біля наміру й над рукою лишають карти і прогноз видимими")
	for locale in ["en", "uk"]:
		Localization.apply_locale(locale)
		hud.relocalize_battle()
		await get_tree().process_frame
		check(intent_hint.info.get_parsed_text() == Localization.text("tutorial.guard_intent")
			and hand_hint.info.get_parsed_text() == Localization.text("tutorial.guard"),
			"Обидві підказки відповідають поточній мові · " + locale)
		for label: RichTextLabel in [intent_hint.info, hand_hint.info]:
			check(label.get_content_height() <= label.size.y,
				"Текст повністю вміщується в підказці · " + locale)

func verify_end_turn_hint(screen: RunScreen, expected: StringName) -> void:
	var hud = screen.hud
	var hint: TutorialHintPanel = hud.tutorial_end_turn_hint
	var button: Button = hud.battle_actions.end_turn_button
	var bounds := hint.get_global_rect()
	var expanded := expected == &"tutorial.resolve_vow"
	check(is_equal_approx(bounds.size.y, hint.expanded_bounds.size.y if expanded else hint.combat_bounds.size.y)
		and (not expanded or bounds.size.y > hint.combat_bounds.size.y),
		"Розмір підказки відповідає її вмісту · " + expected)
	check(hud.tutorial_hint == expected and hint.is_visible_in_tree() and not hud.tutorial_message.visible
		and hint.info.is_visible_in_tree() and hint.inline_icon == button.icon,
		"Підказка біля кнопки містить її пісочний годинник · " + expected)
	check(bounds.end.x < button.get_global_rect().position.x
		and not bounds.intersects(hud.turn_forecast.get_global_rect())
		and get_viewport().get_visible_rect().encloses(bounds)
		and (button in hud.tutorial_spotlight.targets) == (expected != &"tutorial.wave_end"),
		"Підказка біля кнопки не перекриває прогноз · %s · %s / %s"
		% [expected, bounds, hud.turn_forecast.get_global_rect()])
	if expected == &"tutorial.resolve_vow":
		check(hud.turn_forecast not in hud.tutorial_spotlight.targets, "Підказка порядку підсвічує карти")
		var effect: GuardEffects = hud.tutorial_effects
		check(effect.vow_source == (0 if effects_enabled else -1)
			and effect.empowered_card == (1 if effects_enabled else -1),
			"Підказка порядку збігається з ефектом Обітниці")
		var links: Array[Vector2i] = hud.guardian_reference.vow.links
		check(links == [Vector2i(0, 1)] if effects_enabled else links.is_empty(),
			"Іскра в навчанні з’єднує Обітницю з Ударом")
		for card: Button in hud.arena.staged:
			check(card in hud.tutorial_spotlight.targets and card.get_node("PreparedOrder") in hud.tutorial_spotlight.targets,
				"Підсвічені підготовлена карта та її порядковий номер")
	elif expected == &"tutorial.wave_end":
		check(not hud.tutorial_spotlight.visible and hud.tutorial_spotlight.targets.is_empty(),
			"Хвиля гниття не затемнює арену після підготовки карт")
	else:
		check(hud.turn_forecast in hud.tutorial_spotlight.targets, "Підказка прогнозу підсвічує прогноз")
	var previous := TranslationServer.get_locale()
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		hud.relocalize_battle()
		await get_tree().process_frame
		var text := Localization.text(expected)
		var marker := TutorialHintPanel.INLINE_ICON
		var closing_quote := "»" if locale == "uk" else "”"
		var icon_index := text.find(marker)
		var title_start := text.rfind("«" if locale == "uk" else "“", icon_index)
		check(text.count(marker) == 1 and title_start >= 0 and text.contains(closing_quote + " " + marker)
			and hint.info.get_parsed_text() == text.replace(marker, " ")
			and hint.info.get_character_line(title_start) == hint.info.get_character_line(icon_index)
			and bounds.encloses(hint.info.get_global_rect()) and hint.info.get_content_height() <= hint.info.size.y,
			"Годинник стоїть після назви кнопки й підказку видно повністю · " + locale)
	Localization.apply_locale(previous)
	hud.relocalize_battle()
	if expected == &"tutorial.resolve_vow":
		check(await wait_until(func() -> bool: return hud.arena.arrivals.is_empty()),
			"Підготовлені карти завершили переміщення")
		await get_tree().process_frame
	await capture_localized(screen, str(expected).get_slice(".", 1))
	click_at(button.get_global_rect().get_center())
	await verify_tutorial_contact(screen, expected)
	check(await wait_until(func() -> bool: return not screen.resolving), "Анімація обміну завершується")
	check(not hint.visible, "Клік завершує хід і ховає підказку · " + expected)

func verify_tutorial_contact(screen: RunScreen, hint_key: StringName) -> void:
	var hud = screen.hud
	if not check(await wait_until(func() -> bool: return hud.journal.active_summary != null),
		"Обмін доходить до контакту · " + hint_key):
		return
	var reference = hud.guardian_reference
	check(reference.stage == (reference.Stage.CONTACT if effects_enabled else reference.Stage.IDLE),
		"Стан бойової анімації Вартового під час контакту · " + hint_key)
	var effect: Control
	var at_contact: bool
	match hint_key:
		&"tutorial.resolve":
			var guard: GuardEffects = hud.tutorial_effects
			effect = guard
			at_contact = guard.stage == GuardEffects.Stage.CONTACT
		&"tutorial.resolve_vow":
			var ending: ConclusionEffects = hud.battle_conclusion_effects
			effect = ending
			at_contact = ending.mode == ConclusionEffects.Mode.VICTORY
		&"tutorial.wave_end":
			var wave: WaveEffects = hud.rot_wave_effects
			effect = wave
			at_contact = wave.stage == WaveEffects.Stage.CONTACT
			if effects_enabled:
				check(wave.outcome == WaveEffects.Outcome.PARTIAL_BLOCK and wave.blight_gained == 1,
					"Ефект Хвилі показує частковий блок і одну Скверну")
	var effect_visible := effect.is_visible_in_tree()
	check(effect_visible == effects_enabled and (not effects_enabled or at_contact),
		"Ефект контакту відповідає налаштуванню тесту · " + hint_key)
	check(not screen.battle_prompt.visible and not hud.tutorial_spotlight.visible
		and not hud.tutorial_end_turn_hint.visible, "Підказки прибрано на час контакту · " + hint_key)
	if effects_enabled and at_contact and hint_key == &"tutorial.resolve":
		await verify_guard_contact_pause(screen, effect as GuardEffects)
	if effect_visible and not captures.is_empty():
		await get_tree().create_timer(0.12).timeout
		await RenderingServer.frame_post_draw
		var filename := "vfx-" + str(hint_key).get_slice(".", 1) + ".png"
		check(get_viewport().get_texture().get_image().save_png(captures.path_join(filename)) == OK,
			"Збережено кадр ефекту · " + filename)

func verify_guard_contact_pause(screen: RunScreen, effect: GuardEffects) -> void:
	var battle := screen.run.battle
	var finished_turns := battle.turn_history.size()
	check(effect.exchange != null and effect.exchange == screen.hud.journal.active_summary
		and effect.exchange.hero_block_used > 0 and effect.exchange.hero_hp_lost > 0,
		"Ефект часткового блоку Сторожа використовує виконаний обмін")
	var shell := screen.get_parent()
	shell.open_pause()
	var elapsed := effect.elapsed
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused and effect.elapsed == elapsed and effect.stage == GuardEffects.Stage.CONTACT,
		"Пауза зупиняє ефект зіткнення Сторожа")
	shell.resume_run()
	check(await wait_until(func() -> bool: return effect.elapsed > elapsed)
		and battle.turn_history.size() == finished_turns,
		"Після паузи ефект триває без повторного розіграшу обміну")

func verify_and_claim_reward(screen: RunScreen, capture_name: String) -> bool:
	var run := screen.run
	var popup = screen.hud.decision_popup
	if not check(run.phase == Phase.REWARD and popup.visible
		and not run.reward_ids.is_empty(), "Вікно показує доступну нагороду"):
		return false
	await capture_localized(screen, capture_name)
	var first_card: Button = popup.rewards.get_child(0).get_child(0)
	first_card.pressed.emit()
	check(await wait_until(func() -> bool:
		return popup.rewards.find_children("RewardSheen", "ColorRect", true, false).size() == 1),
		"Під час розкриття видно відблиск обраної нагороди")
	if not check(await wait_until(func() -> bool: return popup.reward_ok.is_visible_in_tree()),
		"Розкрита нагорода показує опис і підтвердження"):
		return false
	await capture_localized(screen, capture_name + "-revealed")
	popup.reward_ok.pressed.emit()
	return check(screen.maze_map.visible and run.phase == Phase.EXPLORATION, "Нагорода повертає на карту")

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
		return check(await wait_until(func() -> bool: return screen.room_reveal.result_panel.visible or screen.run.phase != Phase.ROOM_REVEAL),
			"Кубик фізично завершує кидок і підлітає до центру")
	screen._on_room_landed(screen.run.roll_id)
	if screen.room_reveal.result_panel.visible:
		check(screen.room_reveal.get_node("%ResultText").text.contains("1–3"),
			"Другий ворог підсумовує грані кімнатного кидка")
		screen.room_reveal.result_continue.pressed.emit()
	return true

func verify_dice_lesson(shell: Node, screen: RunScreen) -> bool:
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
		and body.text.contains("за дверима") and body.get_visible_line_count() == body.get_line_count(),
		"Перед першим кидком видно коротке пояснення кімнатного кубика")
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
	var reveal := screen.room_reveal
	check(reveal.result_panel.visible and screen.run.phase == Phase.ROOM_REVEAL
		and reveal.get_node("%ResultText").text.contains("1")
		and reveal.get_node("%OutcomeLegend").visible
		and reveal.get_node("%OutcomeLegend").text == Localization.text("tutorial.die_outcomes")
		and get_viewport().gui_get_focus_owner() == null,
		"Результат першого кидка пояснює смужку й не забирає фокус")
	shell.open_pause()
	Localization.apply_locale("en")
	reveal.result_continue.pressed.emit()
	shell.resume_run()
	await get_tree().process_frame
	check(screen.run.roll_id == token + 1 and reveal.result_panel.visible
		and reveal.get_node("%ResultText").text.contains("enemy")
		and reveal.get_node("%OutcomeLegend").text.contains("possibilities"),
		"Пауза й переклад зберігають очікуваний результат")
	await capture_localized(screen, "room-result")
	Localization.apply_locale("uk")
	reveal.result_continue.pressed.emit()
	return check(not reveal.result_panel.visible and screen.enemy_intro.visible,
		"Підтвердження результату відкриває представлення Сторожа")

func verify_revisit_ui(shell: Node, screen: RunScreen) -> bool:
	await get_tree().process_frame
	var map = screen.maze_map
	var lesson: Control = map.lesson_popup
	var body: Label = lesson.get_node("%LessonBody")
	check(not lesson.visible and map.progress.text.contains("3/3")
		and map.buttons[GUARD].get_node("Revisit").visible, "Позначка ? з’являється без автоматичного попапа")
	check(map.buttons[WHISPER].get_node("CurrentPosition").visible
		and not map.buttons[ENTRANCE].get_node("CurrentPosition").visible
		and not map.get_node("%MapSignGuide").visible, "Жетон переходить до поточної кімнати, вступ приховано")
	verify_whisper_passage(map)
	await capture_localized(screen, "revisit-map")
	click_at(map.buttons[GUARD].get_global_rect().get_center())
	click_at(map.confirm_button.get_global_rect().get_center())
	await get_tree().process_frame
	check(lesson.is_visible_in_tree() and screen.run.phase == Phase.EXPLORATION
		and get_viewport().gui_get_focus_owner() == null and body.text.contains("anything changed"),
		"При спробі увійти до ? з’являється коротке пояснення")
	shell.open_pause()
	Localization.apply_locale("uk")
	shell.resume_run()
	await get_tree().process_frame
	check(lesson.visible and body.text.contains("останнього візиту"),
		"Після паузи видно український текст про повторний візит")
	await capture_localized(screen, "revisit-lesson")
	Localization.apply_locale("en")
	click_at(map.lesson_continue.get_global_rect().get_center())
	var reveal := screen.room_reveal
	if not check(await wait_until(func(): return reveal.result_panel.visible),
		"Кубик повторного візиту завершив рух"):
		return false
	var board := reveal.board as BoardView
	var slot := reveal.revisit_result_marker
	var die_position := board.camera.unproject_position(board.die.global_position)
	var slot_position := slot.get_global_transform_with_canvas().origin
	check(not screen.enemy_intro.visible and board.die.visible
		and board.die.face_normal(2).dot(board.camera.global_basis.z) > 0.75,
		"Після руху видно грань 2")
	check(die_position.distance_to(slot_position) < 0.5,
		"Кубик займає слот повернення · %s / %s" % [die_position, slot_position])
	var panel := reveal.result_panel.get_global_rect()
	check(not reveal.get_node("%OutcomeLegend").visible, "Знайома кімната зберігає компактний підпис")
	check(panel.position.y > slot_position.y and get_viewport().get_visible_rect().encloses(panel),
		"Панель повністю вміщується під кубиком · %s / %s" % [panel, slot_position])
	await capture_localized(screen, "unchanged")
	reveal.result_continue.pressed.emit()
	await get_tree().process_frame
	return check(map.visible and not map.graph.has_marker_focus() and map.progress.text.contains("3/3")
		and not lesson.visible and not map.buttons[GUARD].get_node("Revisit").visible,
		"Після перевірки кімнати карта відкривається без фокусу, попап не повторюється")

func verify_whisper_passage(map) -> void:
	var whisper: Button = map.buttons[WHISPER]
	var guard: Button = map.buttons[GUARD]
	var room := whisper.get_global_rect()
	var guard_rect := guard.get_global_rect()
	var badge: Control = whisper.get_node("CurrentPosition")
	var completed: Control = whisper.get_node("Completed")
	var passage := Rect2(guard_rect.get_center().x - 2.0, guard_rect.end.y,
		4.0, room.position.y - guard_rect.end.y)
	check(map.graph.projection.edges.any(func(edge: Array) -> bool: return WHISPER in edge and GUARD in edge)
		and passage.has_area() and not passage.intersects(badge.get_global_rect()),
		"Жетон не закриває прохід від Шепоту до Сторожа")
	check(room.encloses(badge.get_global_rect()) and completed.is_visible_in_tree()
		and not completed.get_global_rect().intersects(badge.get_global_rect()),
		"У кімнаті Шепоту видно і жетон героя, і галочку завершення")

func capture_localized(screen: RunScreen, name: String) -> void:
	if captures.is_empty() or DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		check_popup_layout(screen, name)
		return
	var original := TranslationServer.get_locale()
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		screen.hud.relocalize_battle()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		check_popup_layout(screen, name + " · " + locale)
		var frame := get_viewport().get_texture().get_image()
		var filename := "%s-%s.png" % [name, locale]
		check(frame.save_png(captures.path_join(filename)) == OK, "Збережено кадр · " + filename)
	Localization.apply_locale(original)
	screen.hud.relocalize_battle()
	await get_tree().process_frame

func check_popup_layout(screen: RunScreen, caption: String) -> void:
	var panel: Control
	var labels: Array[Label] = []
	if screen.maze_map.lesson_popup.is_visible_in_tree():
		var lesson: Control = screen.maze_map.lesson_popup
		panel = lesson.get_node("Center/Panel")
		var body: Label = lesson.get_node("%LessonBody")
		labels.assign([body])
		var content_width := maxf(body.get_combined_minimum_size().x,
			maxf(lesson.get_node("%LessonTitle").get_combined_minimum_size().x,
			screen.maze_map.lesson_continue.get_combined_minimum_size().x))
		check(body.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER and panel.size.x < content_width + 65.0,
			"Рамка уроку відповідає відцентрованому напису · " + caption)
	elif screen.room_reveal.result_panel.is_visible_in_tree():
		panel = screen.room_reveal.result_panel
		labels.assign([screen.room_reveal.get_node("%ResultText"), screen.room_reveal.get_node("%OutcomeLegend")])
	elif screen.enemy_intro.is_visible_in_tree():
		panel = screen.enemy_intro.panel
		labels.assign([screen.enemy_intro.get_node("%Introduction"), screen.enemy_intro.get_node("%TutorialHint")])
	elif screen.battle_prompt.is_visible_in_tree():
		panel = screen.battle_prompt.get_node("Layout/Panel")
		labels.assign([screen.battle_prompt.get_node("%Heading"), screen.battle_prompt.get_node("%Explanation")])
	elif screen.hud.decision_popup.is_visible_in_tree():
		var popup = screen.hud.decision_popup
		panel = popup.panel
		labels.assign([popup.event_tutorial_hint, popup.event_description,
			popup.forced_event_summary, popup.reward_hint, popup.reward_name, popup.reward_description])
	elif screen.hud.demo_ending.is_visible_in_tree():
		panel = screen.hud.demo_ending
		labels.assign([screen.hud.ending_story])
	if panel == null:
		return
	var bounds := panel.get_global_rect()
	check(get_viewport().get_visible_rect().encloses(bounds)
		and absf(bounds.get_center().x - get_viewport().get_visible_rect().get_center().x) <= 1.0,
		"Попап повністю видно й відцентровано · " + caption)
	for label in labels:
		if label.is_visible_in_tree() and not label.text.is_empty():
			check(bounds.encloses(label.get_global_rect())
				and label.get_visible_line_count() == label.get_line_count(),
				"У рамці видно весь текст · %s / %s" % [caption, label.name])

func land(screen: RunScreen, record_frames := true) -> void:
	if screen.battle_prompt.visible:
		screen.battle_prompt.continue_button.pressed.emit()
	if screen.enemy_intro.visible:
		screen.enemy_intro.continue_button.pressed.emit()
	screen._on_landed(screen.run.roll_id)
	if screen.resolving or screen.battle_prompt.visible:
		check(not action_hint_visible(screen), "Під час роздачі підказка дії прихована")
	check(await wait_until(func() -> bool: return not screen.resolving), "Анімація роздачі завершується")
	var run: TutorialRun = screen.run
	var lessons := run.lessons
	if run.is_guard_lesson() and run.battle.round_number == 1 and not lessons.seen(lessons.TURN_STAGES):
		check(screen.battle_prompt.visible and screen.battle_prompt.current == lessons.TURN_STAGES,
			"Перший хід починається з пояснення етапів")
	for lesson in 5:
		if not screen.battle_prompt.visible:
			break
		var key: StringName = screen.battle_prompt.current
		check(not action_hint_visible(screen), "Підказка дії прихована під час пояснення · " + key)
		if key == TutorialRun.Lessons.WAVE_SYMBOL:
			check(not screen.run.is_guard_lesson(), "Хвиля пояснюється у бою із Шепотом")
		if key in [TutorialRun.Lessons.FIRST_INTENT, TutorialRun.Lessons.SECOND_INTENT]:
			var expected := ContentText.intent(screen.run.battle.enemy.id, screen.run.battle.intent_slot)
			check(screen.battle_prompt.get_node("%Explanation").text.contains(expected)
				and screen.hud.intent_card in screen.hud.tutorial_spotlight.targets
				and screen.hud.tutorial_spotlight.targets.size() == 2,
				"Результат називає намір і підсвічує карту та кубик")
		var lesson_card: Control = screen.battle_prompt.get_node("%CardLesson")
		if key == lessons.TURN_STAGES:
			var heading: Label = screen.battle_prompt.get_node("%Heading")
			var steps: Label = screen.battle_prompt.get_node("%Explanation")
			check(not lesson_card.visible and heading.is_visible_in_tree() and steps.text.split("\n").size() == 3,
				"Попап етапів містить три кроки перед розбором карт")
		if lesson_card.visible:
			await get_tree().process_frame
			await get_tree().process_frame
			check(get_viewport().get_visible_rect().encloses(lesson_card.get_global_rect()),
				"Приклад карти вміщується на екрані · " + str(key))
			for callout: Array in lesson_card.CALLOUTS[key]:
				check(not lesson_card.get_node("Layout/" + callout[0]).text.is_empty()
					and lesson_card.target_rect(callout[1]).has_area(),
					"Виноска має текст і видиму ціль · %s / %s" % [key, callout[1]])
			if key == TutorialRun.Lessons.FIRST_INTENT:
				check(lesson_card.card.get_node("Name").text == ContentText.intent("enemy_rotting_guard", 0)
					and not lesson_card.target_rect("0/icon").intersects(lesson_card.target_rect("0/number")),
					"На Ударі Сторожа меч і число мають окремі цілі")
			elif key == TutorialRun.Lessons.DEFEND_SYMBOL:
				check(lesson_card.card.get_node("Badge/Cost").text == "1"
					and lesson_card.card.get_node("Footer/Effects").get_child(0).get_node("Content/Metric/Value").text == "5",
					"Збільшений Захист показує справжню ціну та блок")
		if record_frames:
			await capture_localized(screen, "battle-" + str(key))
		screen.battle_prompt.continue_button.pressed.emit()
		if key == lessons.TURN_STAGES:
			check(screen.battle_prompt.visible and screen.battle_prompt.current == lessons.FIRST_INTENT
				and lesson_card.visible and not action_hint_visible(screen),
				"Розбір наміру відкривається одразу після етапів, а підказки дій лишаються прихованими")
	check(not screen.battle_prompt.visible, "Бойові пояснення закриваються після підтверджень")

func action_hint_visible(screen: RunScreen) -> bool:
	var hud = screen.hud
	return hud.tutorial_message.visible or hud.tutorial_intent_hint.visible or hud.tutorial_hand_hint.visible \
		or hud.tutorial_end_turn_hint.visible or hud.message_stone.visible

func end_turn(screen: RunScreen) -> void:
	screen.hud.battle_actions.end_turn_button.pressed.emit()
	check(await wait_until(func() -> bool: return not screen.resolving), "Анімація обміну завершується")

func wait_until(predicate: Callable) -> bool:
	var timeout_ms := 6000 if DisplayServer.get_name() == "headless" else 15000
	var deadline := Time.get_ticks_msec() + timeout_ms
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
