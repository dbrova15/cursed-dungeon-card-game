extends Node

const INTRO := preload("res://game/ui/EnemyIntroPopup.tscn")
const SCREEN := preload("res://game/RunScreen.tscn")
const SILENT_ENEMY := "enemy_bone_priest"
const HOUND := "enemy_bone_hound"
const Phase := DungeonRun.Phase

var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	await verify_presentation()
	await verify_priest_transition(false)
	await verify_priest_transition(true)
	await verify_priest_transition(false, true)
	await verify_timing()
	print("Представлення ворогів · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_presentation() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	add_child(viewport)
	var screen := SCREEN.instantiate() as RunScreen
	viewport.add_child(screen)
	check(screen.start_new_run("normal", 11), "Забіг стартував зі штатним контентом")
	var popup: Control = screen.enemy_intro
	var portrait: TextureRect = popup.get_node("%Portrait")
	var title: Label = popup.get_node("%EnemyName")
	var body: Label = popup.get_node("%Introduction")
	var button: Button = popup.continue_button
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		for target_size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
			viewport.size = target_size
			var button_position := Vector2.INF
			for id: String in Registry.enemies_by_id:
				popup.present(id, screen.hud.enemy_portrait(id))
				for frame in 3:
					await get_tree().process_frame
				check(title.text == ContentText.title("enemy", id) and not body.text.is_empty()
					and body.text == ContentText.field("enemy", id, "intro")
					and portrait.texture != null and portrait.texture == screen.hud.enemy_portrait(id)
					and button.text == ("До бою" if locale == "uk" else "To Battle")
					and viewport.gui_get_focus_owner() == button,
					"Портрет, текст і фокус · %s · %s · %s" % [id, locale, target_size])
				var bounds := Rect2(Vector2.ZERO, Vector2(target_size))
				if button_position == Vector2.INF:
					button_position = button.get_global_rect().position
				check(bounds.encloses(portrait.get_global_rect()) and bounds.encloses(button.get_global_rect())
					and button.get_global_rect().position.is_equal_approx(button_position)
					and title.get_visible_line_count() == title.get_line_count()
					and body.get_visible_line_count() == body.get_line_count()
					and body.get_global_rect().position.y >= title.get_global_rect().end.y
					and button.get_global_rect().position.y >= body.get_global_rect().end.y
					and portrait.get_global_rect().end.x < body.get_global_rect().position.x,
					"Портрет, текст і кнопка в межах екрана · %s · %s · %s" % [id, locale, target_size])
	var remaining: float = popup.timer.time_left
	Localization.apply_locale("uk")
	await get_tree().process_frame
	check(button.text == "До бою" and body.text == ContentText.field("enemy", popup.enemy_id, "intro")
		and popup.timer.time_left <= remaining, "Відкритий попап змінює мову без перезапуску таймера")
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	viewport.push_input(key, true)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	viewport.push_input(release, true)
	check(not popup.visible and screen.displayed_roll == screen.run.roll_id, "Enter запускає перший кидок")
	var initial_roll := screen.run.roll_id
	screen.run.encounter(SILENT_ENEMY)
	screen.refresh()
	check(popup.visible and popup.enemy_id == SILENT_ENEMY and screen.displayed_roll == initial_roll,
		"Наступна зустріч показує нового ворога до кидка")
	button.pressed.emit()
	screen.run.finish_roll(screen.run.roll_id)
	screen.run.roll_intent()
	screen.refresh()
	check(not popup.visible and screen.displayed_roll == screen.run.roll_id,
		"Кидок наступного ходу оминає повторне представлення")
	viewport.free()

func verify_priest_transition(periodic: bool, fatal := false) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	add_child(viewport)
	var screen := SCREEN.instantiate() as RunScreen
	viewport.add_child(screen)
	screen.start_new_run("hardcore", 71)
	var run := screen.run
	run.encounter(SILENT_ENEMY)
	run.face = 3 if fatal else 4
	screen.refresh()
	var popup: Control = screen.enemy_intro
	popup.continue_button.pressed.emit()
	screen.get_node("Board").finish_external(run.roll_id)
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	var battle := run.battle
	battle.hp = 1
	if periodic:
		battle.create_statuses()
		battle.statuses.apply(DungeonBattle.Statuses.LACERATION, "test")
		battle.statuses.begin_exchange()
	else:
		battle.prepared.assign(["strike"])
	if fatal:
		run.hero.hp = 1
	screen.refresh()
	await screen.finish_exchange(run.revision)
	check(battle.turn_history.back().seal_broken, "Смертельна шкода активує перехід Жерця")
	if fatal:
		check(run.phase == Phase.LOST and not popup.visible, "Поразка героя відкривається без вікна другої фази")
		viewport.free()
		return
	check(popup.visible and popup.priest_transition and popup.timer.is_stopped() and not popup.sound.playing
		and screen.displayed_roll != run.roll_id and battle.hp == 11,
		"Жрець перериває бій для пояснення другої фази · періодична шкода=%s" % periodic)
	await verify_priest_copy(viewport, popup)
	get_tree().paused = true
	popup.continue_button.pressed.emit()
	check(popup.visible and screen.displayed_roll != run.roll_id, "Пауза зберігає повідомлення та відкладає кидок")
	get_tree().paused = false
	popup.continue_button.pressed.emit()
	check(not popup.visible and screen.displayed_roll == run.roll_id, "Продовження запускає кидок другої фази")
	screen.get_node("Board").finish_external(run.roll_id)
	run.finish_roll(run.roll_id)
	screen.refresh()
	check(not popup.visible, "Наступний хід Жерця не повторює повідомлення")
	viewport.free()

func verify_priest_copy(viewport: SubViewport, popup: Control) -> void:
	var previous_locale := TranslationServer.get_locale()
	var title: Label = popup.get_node("%EnemyName")
	var body: Label = popup.get_node("%Introduction")
	var button: Button = popup.continue_button
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		for target_size: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
			viewport.size = target_size
			for frame in 3:
				await get_tree().process_frame
			check(title.text == ("Фаза II · Одержимий" if locale == "uk" else "Phase II · Possessed")
				and body.text == Localization.text("enemy_intro.priest_rebirth")
				and body.get_line_count() == body.get_visible_line_count()
				and viewport.get_visible_rect().encloses(button.get_global_rect())
				and viewport.gui_get_focus_owner() == button,
				"Текст другої фази повністю видно · %s · %s" % [locale, target_size])
	Localization.apply_locale(previous_locale)

func verify_timing() -> void:
	var silent: Control = INTRO.instantiate()
	var short_sound: Control = INTRO.instantiate()
	var long_sound: Control = INTRO.instantiate()
	var popups := [silent, short_sound, long_sound]
	for popup in popups:
		add_child(popup)
	silent.appearance_sounds = silent.appearance_sounds.duplicate()
	silent.appearance_sounds.erase(SILENT_ENEMY)
	var sample := AudioStreamWAV.new()
	sample.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(6 * sample.mix_rate)
	sample.data = data
	long_sound.appearance_sounds[HOUND] = sample
	var started := Time.get_ticks_msec()
	var closed_at := {}
	for popup in popups:
		popup.completed.connect(func(): closed_at[popup] = Time.get_ticks_msec() - started)
	var portrait := CatacombArt.texture(HOUND)
	silent.present(SILENT_ENEMY, portrait)
	short_sound.present(HOUND, portrait)
	long_sound.present(HOUND, portrait)
	check(silent.timer.wait_time == 5.0 and silent.sound.stream == null,
		"Мінімум п’ять секунд і відсутній звук для ворога без прив’язки")
	check(short_sound.sound.playing and is_equal_approx(short_sound.sound.stream.get_length(), 3.0)
		and long_sound.sound.playing and is_equal_approx(sample.get_length(), 6.0), "Запущено короткий і довгий звуки")
	await get_tree().create_timer(4.7).timeout
	check(silent.visible and short_sound.visible and long_sound.visible and not short_sound.sound.playing,
		"Короткий звук закінчився, усі попапи ще відкриті")
	await get_tree().create_timer(0.65).timeout
	check(not silent.visible and not short_sound.visible and long_sound.visible and long_sound.sound.playing,
		"Після п’яти секунд відкритий лише попап із довгим звуком")
	await get_tree().create_timer(1.1).timeout
	check(closed_at.get(silent, 0) >= 4950 and closed_at.get(short_sound, 0) >= 4950
		and closed_at.get(long_sound, 0) >= 5950 and not long_sound.visible,
		"Автозакриття відбувається після таймера й фактичного завершення довгого звуку")
	for popup in popups:
		popup.queue_free()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
