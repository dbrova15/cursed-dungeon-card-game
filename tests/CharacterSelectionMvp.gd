extends Node

const SHELL := preload("res://game/bootstrap/GameShell.tscn")
const IDS := ["oathbearer", "punisher", "exile", "huntress", "renegade", "confessor"]
const NAMES := {
	"uk": ["Вартовий", "Каратель", "Вигнанець", "Мисливиця", "Відступник", "Сповідник"],
	"en": ["The Guardian", "The Punisher", "The Exile", "The Huntress", "The Renegade", "The Confessor"],
}

var viewport: SubViewport
var shell: Node
var selection: CharacterSelection
var checks := 0
var failures := 0
var checked: Dictionary = {}
var screenshot_dir := ""

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--screenshots="):
			screenshot_dir = argument.trim_prefix("--screenshots=")
	if not screenshot_dir.is_empty():
		if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(screenshot_dir) != OK:
			push_error("HERO-09 · capture environment unavailable")
			get_tree().quit(1)
			return
	var previous_locale := TranslationServer.get_locale()
	Localization.apply_locale("uk")
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	shell = SHELL.instantiate()
	viewport.add_child(shell)
	selection = shell.character_selection
	var music: AudioStreamPlayer = shell.menu_music
	var opening_level := music.volume_linear
	await frames()
	check(Registry.character_options.size() == IDS.size() and selection.hero_cards.size() == IDS.size(), "HERO-02 · six catalog entries and cards")
	check(GameRoot.ready_to_play and shell.menu.visible and not selection.visible and shell.battle == null, "HERO-01 · fresh home")
	if failures > 0:
		await finish(previous_locale)
		return

	var track := music.stream as AudioStreamOggVorbis
	check(music.playing and track != null and track.loop and is_equal_approx(track.get_length(), 170.0)
		and track.resource_path.ends_with("cursed_dungeon_theme.ogg"),
		"Головне меню вмикає нову тему тривалістю 2 хв 50 с із повтором")
	await get_tree().create_timer(0.20).timeout
	check(is_zero_approx(opening_level) and music.volume_linear > opening_level
		and music.volume_linear < shell.menu_music_volume, "Тема при запуску поступово наростає з нуля")
	var music_position := music.get_playback_position()
	await click(shell.menu.get_node("%NewGame"))
	check(selection.visible and not shell.menu.visible and shell.intro == null and shell.battle == null,
		"HERO-01 · mouse opens only the selection")
	check(shell.menu_click.playing and shell.menu_click.stream.resource_path.ends_with("ui_button_press.wav"),
		"Нова гра використовує спільний звук кнопки")
	check(music.playing and music.get_playback_position() >= music_position and music_position > 0.0,
		"Вибір персонажа продовжує ту саму музику з поточної позиції")
	check(selection.selected_id == IDS[0] and selection.hero_cards[0].has_focus() and not selection.start_button.disabled,
		"HERO-01 · default and focus")

	for index in IDS.size():
		await click(selection.hero_cards[index])
		verify_hero(index, "uk")
		await capture(IDS[index])
	music_position = music.get_playback_position()
	await click(selection.back_button)
	check(shell.menu.visible and not selection.visible and shell.battle == null, "HERO-01 · Back leaves no run")
	check(music.playing and music.get_playback_position() >= music_position,
		"Повернення з вибору до меню продовжує трек")
	await click(shell.menu.get_node("%NewGame"))
	check(selection.selected_id == IDS[0] and selection.hero_cards[0].has_focus(), "HERO-01 · reopen resets selection")

	Localization.apply_locale("en")
	await frames()
	for index in IDS.size():
		selection.hero_cards[index].pressed.emit()
		verify_hero(index, "en")
	for index in IDS.size():
		selection.hero_cards[index].pressed.emit()
	selection.hero_cards[3].pressed.emit()
	check(selection.selected_id == "huntress" and selection.start_button.disabled,
		"HERO-08 · last of rapid selections wins")

	await verify_layouts()
	verify_rejections()
	await verify_start()
	await finish(previous_locale)

func verify_hero(index: int, locale: String) -> void:
	var id: String = IDS[index]
	var data := Registry.character_options[index]
	var active := index == 0
	var art := selection.hero_art
	var card := selection.hero_cards[index]
	var role: Label = selection.get_node("%Role")
	var play_style: Label = selection.get_node("%PlayStyle")
	check(selection.selected_id == id and art.texture.resource_path == data.full_art_path
		and art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		and art.self_modulate == Color.WHITE, "HERO-02 · portrait " + locale + " " + id)
	check(art.texture.get_size() == Vector2(512, 768) and art.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR
		and card.portrait.texture.resource_path == data.portrait_path
		and card.portrait.texture.get_size() == Vector2(192, 288)
		and card.portrait.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR,
		"HERO-02 · textures sized for the two slots " + locale + " " + id)
	check(selection.get_node("%HeroName").text == NAMES[locale][index]
		and role.text == Localization.text(data.role)
		and selection.get_node("%Summary").text == Localization.text(data.description)
		and selection.get_node("%Biography").text == Localization.text(data.biography)
		and play_style.text == Localization.text(data.play_style)
		and role.get_index() < play_style.get_index()
		and play_style.get_index() < selection.details_scroll.get_index(),
		"HERO-02 · profile " + locale + " " + id)
	check(card.lock_badge.visible != active and selection.profile_lock.visible != active
		and (art.material == selection.locked_portrait_material) != active
		and card.portrait.self_modulate == (Color.WHITE if active else card.locked_portrait_tint)
		and not card.has_node("%StatusLabel") and not selection.has_node("%PortraitLock"),
		"HERO-03 · lock indicators " + locale + " " + id)
	var pressed := selection.hero_cards.filter(func(hero_card: HeroPortraitCard): return hero_card.button_pressed)
	var availability_key := "selection.available" if active else "selection.unavailable"
	check(pressed == [selection.hero_cards[index]] and not selection.hero_cards[index].disabled
		and selection.start_button.disabled != active
		and selection.start_button.visible == active
		and selection.get_node("%Availability").text == Localization.text(availability_key)
		and card.accessibility_name.contains(Localization.text(availability_key))
		and selection.start_button.text == Localization.text("selection.start"),
		"HERO-03 · selection and availability " + locale + " " + id)
	check(shell.battle == null and shell.intro == null, "HERO-01 · preview never starts " + locale + " " + id)

func verify_layouts() -> void:
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		viewport.size = resolution
		viewport.size_2d_override = Vector2i(1280, 720)
		viewport.size_2d_override_stretch = true
		selection.hero_cards[0].pressed.emit()
		await frames()
		var frame := selection.get_viewport_rect()
		var portrait := selection.hero_art.get_global_rect()
		var info := selection.description_panel.get_global_rect()
		var row := selection.roster.get_global_rect()
		var start := selection.start_button.get_global_rect()
		var details := selection.details_scroll.get_node("Details") as Control
		check(frame.encloses(portrait) and frame.encloses(info) and frame.encloses(row) and frame.encloses(start)
			and not portrait.intersects(info) and row.position.y >= info.end.y and start.position.y >= row.end.y,
			"HERO-07 · scene layout %s" % [resolution])
		for locale: String in NAMES:
			Localization.apply_locale(locale)
			for index in IDS.size():
				selection.hero_cards[index].pressed.emit()
				await frames()
				var scroll := selection.details_scroll.get_v_scroll_bar()
				check(scroll.max_value <= scroll.page + 1 and details.size.x <= selection.details_scroll.size.x,
					"HERO-07 · complete text %s %s %s" % [resolution, locale, IDS[index]])
			if resolution.x == 1920 and not screenshot_dir.is_empty():
				var index := 0 if locale == "uk" else 4
				selection.hero_cards[index].pressed.emit()
				selection.hero_cards[index].grab_focus()
				await capture("%s-%s-1920x1080" % [IDS[index], locale])
	selection.hero_cards[5].pressed.emit()
	viewport.size = Vector2i(1280, 720)
	await frames()

func verify_rejections() -> void:
	for id: String in ["punisher", "exile", "huntress", "renegade", "confessor", "missing"]:
		var trial := DungeonRun.new()
		var accepted := trial.start(239, "normal", id)
		shell.start_run(id)
		check(not accepted and trial.hero == null and trial.cards.is_empty() and trial.route.is_empty() and trial.revision == 0
			and shell.battle == null and shell.intro == null and selection.visible,
			"HERO-03 · direct launch rejects " + id)
	selection.start_button.pressed.emit()
	check(shell.intro == null and shell.battle == null, "HERO-03 · disabled signal cannot start")

func verify_start() -> void:
	var music: AudioStreamPlayer = shell.menu_music
	var music_position := music.get_playback_position()
	selection.hero_cards[0].pressed.emit()
	check(not selection.start_button.disabled, "HERO-03 · Guardian re-enables confirmation")
	await click(selection.start_button)
	check(shell.menu_click.playing, "Підтвердження персонажа використовує спільний клік")
	selection.start_button.pressed.emit()
	await get_tree().create_timer(0.30).timeout
	var intro: Control = shell.intro
	check(intro != null and shell.battle == null and not selection.visible, "HERO-04 · selection confirmation opens one intro")
	if intro == null:
		return
	check(music.playing and music.get_playback_position() >= music_position,
		"Під час вступу тема меню продовжується")
	await click(intro.continue_button)
	check(shell.menu_click.playing, "Кнопка вступу використовує спільний клік")
	check(music.playing and shell.battle == null, "Тема ще звучить під час виходу зі вступу")
	intro.continue_button.pressed.emit()
	await get_tree().create_timer(intro.fade_out_seconds + 0.10).timeout
	var screen: RunScreen = shell.battle
	var runs := shell.get_children().filter(func(child: Node): return child is RunScreen)
	check(screen != null and runs == [screen] and shell.intro == null, "HERO-04 · one run after repeat confirmation")
	if screen == null:
		return
	var ambience: AudioStreamPlayer = screen.run_audio.ambience
	check(music.playing and ambience.playing and ambience.volume_linear < db_to_linear(screen.run_audio.ambience_volume_db),
		"Після вступу обидва потоки звучать під час плавного переходу")
	var transition_levels := Vector2(music.volume_linear, ambience.volume_linear)
	await get_tree().create_timer(0.35).timeout
	check(music.playing and music.volume_linear < transition_levels.x and ambience.volume_linear > transition_levels.y,
		"Тема спадає, поки атмосфера катакомб наростає")
	var run := screen.run
	var base := Registry.get_player_archetype(IDS[0])
	var expected_cards := DeckFactory.create_starting_deck(Registry, base.starting_deck, false).draw_pile
	check(run.archetype_id == IDS[0] and run.cards == expected_cards and run.hero.hp_max == int(base.base_stats.hp)
		and run.hero.energy_max == int(base.base_stats.energy_per_turn) and run.oath.id == base.starting_oath
		and run.difficulty == "hardcore" and run.profile == Registry.difficulty_profiles.hardcore
		and run.current_room().kind == "battle", "HERO-04 · Guardian starts the demo with the Hardcore profile")
	var popup := screen.enemy_intro
	var board := screen.get_node("Board")
	check(popup.is_visible_in_tree() and popup.enemy_id == run.battle.enemy.id and board.active_token < 0,
		"Перший ворог представлений відразу після вступу, кубик ще чекає")
	await get_tree().create_timer(5.60).timeout
	check(not music.playing and is_zero_approx(music.volume_linear) and ambience.playing
		and is_equal_approx(ambience.volume_db, screen.run_audio.ambience_volume_db),
		"Плавний перехід закінчується штатною гучністю катакомб")
	check(popup.is_visible_in_tree() and not popup.sound.playing and run.phase == DungeonRun.Phase.ROLL_INTENT,
		"Перший попап лишається після завершення звуку й часу автоматичного показу")
	await click(popup.continue_button)
	check(not popup.visible and board.active_token == run.roll_id and shell.menu_click.playing,
		"«До бою» відтворює клік і запускає перший кидок")
	for difficulty_id: String in ["easy", "normal"]:
		var trial := DungeonRun.new()
		check(trial.start(239, difficulty_id) and trial.profile == Registry.difficulty_profiles[difficulty_id],
			"HERO-04 · internal run uses the explicit profile " + difficulty_id)
	shell.return_to_menu()
	check(music.playing and not ambience.playing and is_equal_approx(music.volume_linear, shell.menu_music_volume),
		"Після забігу тема меню одразу повертається до штатної гучності")

func capture(id: String) -> void:
	if screenshot_dir.is_empty():
		return
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	check(image != null and not image.is_empty() and image.save_png(screenshot_dir.path_join(id + ".png")) == OK,
		"HERO-09 · capture " + id)

func click(button: Control) -> void:
	await frames()
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.pressed = true
	viewport.push_input(event, true)
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	viewport.push_input(event, true)
	await frames()

func frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

func finish(previous_locale: String) -> void:
	Localization.apply_locale(previous_locale)
	if shell.battle != null:
		shell.return_to_menu()
	viewport.queue_free()
	# Мікшер асинхронно звільняє звуки, зупинені при виході з бою.
	await get_tree().create_timer(0.15).timeout
	print("Вибір персонажа · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition or checked.has(label):
		failures += 1
		push_error(label)
	checked[label] = true
