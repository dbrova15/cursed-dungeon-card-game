extends Node

const P := DungeonRun.Phase
const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Simulation := preload("res://tests/Balance.gd")
const UK := preload("res://game/localization/uk.po")
const EN := preload("res://game/localization/en.po")
const PLURALS := ["choice.remove_corruption", "hud.mulligan_hint", "journal.outcome", "notice.cleansing"]

var checks := 0
var failures := 0

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	verify.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)

func verify() -> void:
	var initial: GamePreferences = GameRoot.preferences
	var path := "user://localization-test-%d.cfg" % Time.get_ticks_usec()
	verify_catalogs()
	verify_rules()
	verify_preferences(path)
	var legacy := ConfigFile.new()
	legacy.set_value(GamePreferences.SECTION, "locale", "uk")
	legacy.set_value(GamePreferences.SECTION, "difficulty_id", "easy")
	check(legacy.save(path) == OK, "Підготовлено старий файл налаштувань")
	GameRoot.preferences = GamePreferences.new(path)
	GameRoot.preferences.load_values()
	Localization.apply_locale(GameRoot.preferences.locale)
	await verify_menu()
	GameRoot.preferences = initial
	Localization.apply_locale(initial.locale)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	# Аудіомікшер звільняє зупинені потоки асинхронно.
	await get_tree().create_timer(0.10).timeout
	print("Локалізація й меню · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_catalogs() -> void:
	var uk_keys := Array(UK.get_message_list())
	var en_keys := Array(EN.get_message_list())
	uk_keys.sort()
	en_keys.sort()
	check(UK.get_locale() == "uk" and EN.get_locale() == "en", "Обидві локалі визначено в каталогах")
	check(not uk_keys.is_empty() and uk_keys == en_keys, "Однаковий набір ключів у двох каталогах")
	var placeholders := RegEx.create_from_string("\\{[a-z_]+\\}")
	for raw in uk_keys:
		var key := String(raw)
		if key in PLURALS:
			continue
		var uk := String(UK.get_message(key))
		var en := String(EN.get_message(key))
		var uk_tokens: Array = placeholders.search_all(uk).map(func(item: RegExMatch): return item.get_string())
		var en_tokens: Array = placeholders.search_all(en).map(func(item: RegExMatch): return item.get_string())
		uk_tokens.sort()
		en_tokens.sort()
		check(not uk.is_empty() and not en.is_empty() and uk_tokens == en_tokens, "Повний переклад і параметри · " + key)
	for id in Registry.cards_by_id:
		var model := Registry.get_card(id)
		require_keys(uk_keys, "card." + str(id), ["name", "description", "tooltip"] if model.has("tooltip") else ["name", "description"])
	for id in Registry.enemies_by_id:
		require_keys(uk_keys, "enemy." + str(id), ["name", "intro", "intent.a.name", "intent.b.name", "intent.c.name"])
	for id in Registry.events_by_id:
		require_keys(uk_keys, "event." + str(id), ["name", "description"])
		for choice_id in Registry.get_event(id).choices:
			require_keys(uk_keys, "event." + str(id) + ".choice." + str(choice_id), ["name"])
	for id in Registry.rewards_by_id:
		require_keys(uk_keys, "reward." + str(id), ["name"])
	for id in Registry.oaths_by_id:
		require_keys(uk_keys, "oath." + str(id), ["name"])
	for id in Registry.player_archetypes_by_id:
		require_keys(uk_keys, "hero." + str(id), ["name", "description"])

	var numbers := [0, 1, 2, 5, 11, 21, 22]
	var forms := [["ходів", "хід", "ходи", "ходів", "ходів", "хід", "ходи"],
		["turns", "turn", "turns", "turns", "turns", "turns", "turns"]]
	for lang in Localization.LOCALES.size():
		Localization.apply_locale(Localization.LOCALES[lang])
		for index in numbers.size():
			var outcome := Localization.quantity("journal.outcome", numbers[index], {"outcome": "•", "hp": 12})
			check("%d %s ·" % [numbers[index], forms[lang][index]] in outcome and "{hp}" not in outcome,
				"Форма числа й підстановка · %s · %d" % [Localization.LOCALES[lang], numbers[index]])
	TranslationServer.remove_translation(EN)
	Localization.apply_locale("en")
	check(Localization.text("menu.new_game") == "Нова гра", "При відсутньому англійському записі працює український fallback")
	check(Localization.text("test.absent_key") == "Text unavailable", "Ключ без перекладу дає локалізований маркер")
	TranslationServer.add_translation(EN)
	check(Localization.text("menu.new_game") == "New Game", "Англійський каталог відновлено")

func require_keys(keys: Array, prefix: String, suffixes: Array) -> void:
	check(suffixes.all(func(suffix: String): return prefix + "." + suffix in keys), "Каталог контенту · " + prefix)

func verify_preferences(path: String) -> void:
	var preferences := GamePreferences.new(path)
	preferences.load_values()
	check(preferences.locale == "en" and not FileAccess.file_exists(path),
		"Перший запуск вибирає англійську без запису файла")
	check(not preferences.fullscreen, "Перший запуск відкриває гру у вікні")
	check(GamePreferences.AUDIO_BUSES.all(func(bus: StringName): return preferences.audio_volume(bus) == 100),
		"Усі регулятори починають зі штатної гучності")
	check(preferences.set_language("uk") == OK, "Записано вибір української мови")
	check(preferences.set_fullscreen(true) == OK, "Записано повноекранний режим")
	check(preferences.set_audio_volume(&"Music", 42) == OK and preferences.set_audio_volume(&"UI", 0) == OK,
		"Збережено часткову гучність музики й вимкнення інтерфейсу")
	var restarted := GamePreferences.new(path)
	restarted.load_values()
	check(restarted.locale == "uk", "Збережена українська має перевагу над англійською за замовчуванням")
	check(restarted.fullscreen, "Повноекранний режим переживає зміну гучності й повторне завантаження")
	check(restarted.audio_volume(&"Music") == 42 and restarted.audio_volume(&"UI") == 0,
		"Гучність і вимкнення збереглися після повторного завантаження")
	var broken := ConfigFile.new()
	broken.set_value("preferences", "locale", 999)
	broken.set_value("preferences", "difficulty_id", "easy")
	check(broken.save(path) == OK, "Створено приклад частково некоректних налаштувань")
	restarted.load_values()
	check(restarted.locale == "en", "Невалідна мова відновлює англійську")
	check(not restarted.fullscreen, "Файл без режиму екрана відкриває віконний режим")
	check(restarted.audio_volume(&"Music") == 100, "Старий файл без секції аудіо відновлює штатну гучність")
	broken.set_value("audio", "Music", 58)
	broken.set_value("audio", "UI", 101)
	broken.set_value("audio", "Ambience", "loud")
	broken.set_value(GamePreferences.DISPLAY_SECTION, "fullscreen", "true")
	check(broken.save(path) == OK, "Підготовлено файл із частково невалідною гучністю")
	restarted.load_values()
	check(not restarted.fullscreen, "Некоректний режим екрана відновлює віконний режим")
	check(restarted.audio_volume(&"Music") == 58 and restarted.audio_volume(&"UI") == 100
		and restarted.audio_volume(&"Ambience") == 100, "Кожен регулятор завантажується окремо")
	check(restarted.set_audio_volume(&"Music", -1) == ERR_INVALID_PARAMETER
		and restarted.set_audio_volume(&"Missing", 50) == ERR_INVALID_PARAMETER
		and restarted.audio_volume(&"Music") == 58, "Невалідна шина чи гучність не змінюють налаштування")
	check(restarted.set_language("pl") == ERR_INVALID_PARAMETER and restarted.locale == "en", "Відхилення непідтримуваної мови")
	var stored_legacy := ConfigFile.new()
	check(stored_legacy.load(path) == OK and stored_legacy.has_section_key(GamePreferences.SECTION, "difficulty_id"),
		"Завантаження старого файла не переписує його")
	var saved := ConfigFile.new()
	check(restarted.set_language("uk") == OK and saved.load(path) == OK
		and not saved.has_section_key(GamePreferences.SECTION, "difficulty_id")
		and saved.get_value(GamePreferences.SECTION, "locale", "") == "uk"
		and saved.get_value(GamePreferences.AUDIO_SECTION, "Music", 0) == 58,
		"Наступний запис зберігає мову й гучність без застарілого поля складності")
	var denied := GamePreferences.new(path + "/settings.cfg")
	check(denied.set_language("uk") != OK and denied.locale == "uk", "При відмові запису налаштування сеансу діє")
	check(denied.set_audio_volume(&"SFX", 38) != OK and denied.audio_volume(&"SFX") == 38,
		"При відмові запису гучність сеансу діє")
	check(denied.set_fullscreen(true) != OK and denied.fullscreen, "При відмові запису режим екрана діє в сеансі")
	var invalid := FileAccess.open(path, FileAccess.WRITE)
	invalid.store_string("[preferences\nlocale=\"en\"")
	invalid.close()
	restarted.load_values()
	check(restarted.locale == "en" and restarted.audio_volume(&"Music") == 100,
		"Непридатний для розбору файл відновлює штатну мову й гучність")

func verify_rules() -> void:
	var simulator := Simulation.new()
	for profile: String in ContentCheck.PROFILES:
		Localization.apply_locale("uk")
		var uk := simulator.simulate(11, profile, "tactical")
		Localization.apply_locale("en")
		var en := simulator.simulate(11, profile, "tactical")
		check(uk == en and uk.status != "interrupted", "Однакові наслідки повного забігу у двох локалях · " + profile)
	simulator.free()

func verify_menu() -> void:
	var shell := Shell.instantiate()
	add_child(shell)
	await get_tree().process_frame
	var menu: Control = shell.get_node("MainMenu")
	var new_game: Button = menu.get_node("%NewGame")
	var open_settings: Button = menu.get_node("%OpenSettings")
	var open_help: Button = menu.get_node("%OpenHelp")
	var back: Button = menu.get_node("%Back")
	var settings: ScrollContainer = menu.get_node("%Settings")
	var help: Control = menu.get_node("%Help")
	var rules: ScrollContainer = help.get_node("%RulesScroll")
	var background: Control = menu.get_node("TheLastPrayer")
	var background_view: SubViewport = background.get_node("RenderViewport")
	var background_stage := background_view.get_node("Stage")
	check(new_game.text == "Нова гра" and shell.battle == null, "Збережений вибір відкриває перший екран українською")
	check(background.is_visible_in_tree() and background.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and background_view.gui_disable_input and background_stage.is_processing()
		and not background_stage.get_node("GateBats").visible, "Анімований фон меню працює без кажанів і не приймає ввід")
	check(menu.get_node_or_null("%LoadGame") == null and menu.get_node_or_null("%LoadNote") == null,
		"Головне меню демо не має заглушки завантаження")
	open_help.pressed.emit()
	await press_escape()
	check(menu.get_node("%Home").is_visible_in_tree() and open_help.has_focus(), "Esc повертає фокус на Правила")
	open_settings.pressed.emit()
	check(settings.is_visible_in_tree() and settings.get_node("%AudioMixer/MusicLabel").text == "Музика",
		"Регулятори гучності доступні українською")
	check(settings.get_node_or_null("Fields/Difficulty") == null and settings.get_node("%Ukrainian").has_focus(),
		"Налаштування меню фокусують активну мову")
	var windowed: Button = settings.get_node("%Windowed")
	var fullscreen: Button = settings.get_node("%Fullscreen")
	check(windowed.is_visible_in_tree() and windowed.button_pressed and windowed.text == "Віконний"
		and fullscreen.text == "Повноекранний", "Режим екрана доступний українською, віконний режим вибрано")
	fullscreen.pressed.emit()
	check(fullscreen.button_pressed and not windowed.button_pressed and GameRoot.preferences.fullscreen,
		"Повноекранний режим одразу позначено як активний")
	var language: Button = settings.get_node("%English")
	language.pressed.emit()
	await get_tree().process_frame
	check(language.button_pressed and not settings.get_node("%Ukrainian").button_pressed
		and language.text == "✓ English" and settings.get_node("%Ukrainian").text == "Українська"
		and settings.is_visible_in_tree() and menu.get_node("%PageTitle").text == "Settings"
		and settings.get_node("%AudioMixer/AmbienceLabel").text == "Dungeon Ambience",
		"Екран налаштувань негайно переходить на англійську")
	check(fullscreen.button_pressed and fullscreen.text == "Fullscreen" and windowed.text == "Windowed",
		"Переклад налаштувань зберігає вибраний режим екрана")
	var fields: Control = settings.get_node("Fields")
	check(not settings.get_v_scroll_bar().visible and settings.get_global_rect().encloses(fields.get_global_rect())
		and menu.get_viewport_rect().encloses(menu.submenu.get_global_rect()),
		"Усі налаштування головного меню вміщуються на екрані без прокручування")
	windowed.pressed.emit()
	var stored_display := GamePreferences.new(GameRoot.preferences.settings_path)
	stored_display.load_values()
	check(windowed.button_pressed and not fullscreen.button_pressed and not stored_display.fullscreen,
		"Повернення у віконний режим зберігається")
	await verify_audio_settings(settings)
	back.pressed.emit()
	open_help.pressed.emit()
	await get_tree().process_frame
	check(help.is_visible_in_tree() and rules.has_focus()
		and rules.get_node("Sections/Opening/Body").text.contains("twice in a row")
		and rules.get_node("Sections/Hand/Body").text.contains("costs 3 HP"),
		"Англійська довідка з правилами та фокусом")
	var scroll := InputEventKey.new()
	scroll.keycode = KEY_PAGEDOWN
	scroll.pressed = true
	get_viewport().push_input(scroll)
	await get_tree().process_frame
	check(rules.scroll_vertical > 0, "Довідка прокручується клавіатурою")
	back.pressed.emit()
	if new_game.disabled:
		check(false, "Нова гра доступна з коректними даними")
		return
	new_game.pressed.emit()
	check(shell.character_selection.visible and shell.battle == null, "Нова гра відкриває вибір без забігу")
	new_game.pressed.emit()
	await confirm_character_and_intro(shell)
	var battle: Node = shell.battle
	check(battle != null and shell.battle == battle and battle.run.difficulty == "hardcore"
		and battle.run.current_room().kind == "battle",
		"Новий забіг із головного меню запускає Hardcore")
	check(not background.is_visible_in_tree() and not background_stage.is_processing()
		and background_view.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"Під час забігу фон меню зупиняє анімацію й рендер")
	if battle == null:
		return
	var run: DungeonRun = battle.run
	check(battle.enemy_intro.visible and battle.enemy_intro.continue_button.text == "To Battle",
		"Знайомство з першим ворогом відкривається англійською")
	battle.enemy_intro.continue_button.pressed.emit()
	run.finish_roll(run.roll_id)
	battle.refresh()
	await get_tree().process_frame
	var hud: Control = battle.hud
	check(hud.title.text == "Opening Hand" and hud.get_node("Dungeon").text == "Room 1/%d" % run.route.size(),
		"Перша рука й номер кімнати англійською без підпису складності")
	check(hud.intent_card.get_node("Name").text == ContentText.intent(run.battle.enemy.id, run.battle.intent_slot)
		and "damage" in hud.intent_card.tooltip_text, "Ім’я та розрахований опис наміру перекладено")
	run.route[run.room] = {"kind": "event", "id": "bone_altar", "risky": false}
	run.phase = P.EVENT
	battle.refresh()
	await get_tree().process_frame
	check(hud.decision_popup.heading.text == "Bone Altar" and "ritual dagger" in hud.decision_popup.event_description.text,
		"Англійський опис події")
	run.add_corruption(1)
	run.reward_ids.assign(["purification_scroll", "endurance_mark", "blade"])
	run.reward_source = "battle"
	run.phase = P.REWARD
	battle.refresh()
	await get_tree().process_frame
	check(hud.decision_popup.heading.text == "Reward" and hud.decision_popup.reward_hint.text.begins_with("Battle won"),
		"Англійська післябойова нагорода")
	var hidden: Button = hud.decision_popup.rewards.get_child(1).get_child(0)
	check(hidden.accessibility_name == "Face-down reward 2" and hidden.tooltip_text.is_empty(),
		"Англійська назва для доступності приховує вміст закритої нагороди")
	run.reward_ids.assign(["purification_scroll", "endurance_mark"])
	battle.refresh()
	await get_tree().process_frame
	var mark_summary: Label = hud.decision_popup.rewards.get_child(1).get_child(1)
	check("−2 damage" in mark_summary.text and "2.0" not in mark_summary.text, "Цілі числа в описі ефекту JSON")
	run.phase = P.LOST
	battle.refresh()
	await get_tree().process_frame
	var return_button: Button = hud.ending_menu
	check(return_button.text == "Main Menu" and return_button.has_focus() and hud.ending_result.text == "Defeat",
		"Написи підсумку перекладено, повернення до меню має початковий фокус")
	return_button.pressed.emit()
	check(menu.visible and shell.battle == null and GameRoot.preferences.locale == "en",
		"Меню після завершення зберігає вибрану мову")
	check(background.is_visible_in_tree() and background_stage.is_processing()
		and background_view.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE,
		"Повернення до меню відновлює анімований фон")
	new_game.pressed.emit()
	await confirm_character_and_intro(shell)
	battle = shell.battle
	if battle == null:
		check(false, "Повторний вибір запускає забіг")
		shell.queue_free()
		return
	battle.enemy_intro.continue_button.pressed.emit()
	battle.run.phase = P.WON
	battle.refresh()
	await get_tree().create_timer(0.05).timeout
	battle.hud.ending_menu.pressed.emit()
	check(menu.visible and shell.battle == null, "Перемога також повертає до меню")
	GameRoot.ready_to_play = false
	menu.show_home()
	new_game.pressed.emit()
	check(new_game.disabled and open_help.has_focus() and shell.battle == null and menu.get_node("%StartError").is_visible_in_tree(),
		"Помилка даних залишає меню доступним і блокує створення забігу")
	open_help.pressed.emit()
	check(help.is_visible_in_tree(), "При помилці даних доступна довідка")
	GameRoot.ready_to_play = true
	await get_tree().create_timer(0.10).timeout
	shell.queue_free()

func confirm_character_and_intro(shell: Node) -> void:
	var selection: CharacterSelection = shell.character_selection
	selection.start_button.pressed.emit()
	await get_tree().create_timer(selection.transition_seconds + 0.05).timeout
	var intro: Control = shell.intro
	check(intro != null and shell.battle == null, "Вибір відкриває один вступ до бою")
	if intro != null:
		check(intro.continue_button.text == "Enter the Darkness" and intro.continue_button.has_focus(),
			"Вступ успадкував мову меню й отримав фокус")
		intro.fade_out_seconds = 0.0
		intro.continue_button.pressed.emit()
		intro.continue_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame

func verify_audio_settings(settings: Control) -> void:
	var mixer: GridContainer = settings.get_node("%AudioMixer")
	for bus in GamePreferences.AUDIO_BUSES:
		var slider := mixer.get_node(NodePath(bus)) as HSlider
		check(slider.is_visible_in_tree() and slider.min_value == 0 and slider.max_value == 100
			and slider.value == 100, "Штатний діапазон регулятора · %s" % bus)
		var index := AudioServer.get_bus_index(bus)
		var base := AudioServer.get_bus_volume_db(index)
		slider.value = 0
		check(AudioServer.is_bus_mute(index) and GameRoot.preferences.audio_volume(bus) == 0,
			"Нуль вимикає шину · %s" % bus)
		slider.value = 50
		check(not AudioServer.is_bus_mute(index) and is_equal_approx(AudioServer.get_bus_volume_db(index), base + linear_to_db(0.5)),
			"Половина рівня одразу застосовується в мікшері · %s" % bus)
		slider.value = 100
		check(is_equal_approx(AudioServer.get_bus_volume_db(index), base), "100%% повертає авторський рівень · %s" % bus)
	var music: HSlider = mixer.get_node("Music")
	var ambience_index := AudioServer.get_bus_index(&"Ambience")
	var ambience_db := AudioServer.get_bus_volume_db(ambience_index)
	var snapshot := GamePreferences.new(GameRoot.preferences.settings_path)
	music.drag_started.emit()
	music.value = 64
	snapshot.load_values()
	check(GameRoot.preferences.audio_volume(&"Music") == 64 and snapshot.audio_volume(&"Music") == 100
		and mixer.get_node("MusicValue").text == "64%", "Значення оновлюється під час перетягування")
	music.drag_ended.emit(true)
	snapshot.load_values()
	check(snapshot.audio_volume(&"Music") == 64 and is_equal_approx(AudioServer.get_bus_volume_db(ambience_index), ambience_db),
		"Відпускання зберігає музику окремо від фону катакомб")
	music.grab_focus()
	var left := InputEventKey.new()
	left.keycode = KEY_LEFT
	left.pressed = true
	get_viewport().push_input(left)
	await get_tree().process_frame
	snapshot.load_values()
	check(music.value == 63 and snapshot.audio_volume(&"Music") == 63,
		"Клавіатура змінює і зберігає гучність сфокусованого повзунка")
	for pressed in [true, false]:
		var right := InputEventJoypadButton.new()
		right.button_index = JOY_BUTTON_DPAD_RIGHT
		right.pressed = pressed
		Input.parse_input_event(right)
		Input.flush_buffered_events()
		await get_tree().process_frame
	check(music.value == 68 and music.has_focus(), "Геймпад змінює гучність на 5 відсоткових пунктів зі збереженням фокуса")
	music.value = 100

func press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	get_viewport().push_input(event)
	await get_tree().process_frame
