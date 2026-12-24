extends Node

const INTRO := preload("res://game/ui/screens/IntroScreen.tscn")
const ART_PATH := "res://game/assets/art/intro/forgotten_catacombs_intro.png"
const STANDARD_SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const COPY := {
	"uk": ["Забуті катакомби", "Рівень I", "Увійти в темряву", "щось у мороці помічає твою присутність."],
	"en": ["Forgotten Catacombs", "Level I", "Enter the Darkness", "something in the dark notices your presence."],
}

var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var initial_locale := TranslationServer.get_locale()
	var viewport := SubViewport.new()
	viewport.size = STANDARD_SIZES[0]
	add_child(viewport)
	Localization.apply_locale("uk")
	var intro := INTRO.instantiate()
	var overlay: ColorRect = intro.get_node("FadeOverlay")
	var button: Button = intro.get_node("%ContinueButton")
	var completed: Array[float] = []
	intro.continue_requested.connect(func() -> void: completed.append(overlay.color.a))
	viewport.add_child(intro)
	check(overlay.color.a == 1.0 and intro.fade_in_seconds == 1.0 and intro.fade_out_seconds == 0.5,
		"INTRO-03 · старт з чорного й налаштування переходів")
	check(viewport.gui_get_focus_owner() == button and not button.disabled and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"INTRO-03 · фокус і доступність кнопки від початку")
	var background: TextureRect = intro.get_node("Background")
	check(background.texture.resource_path == ART_PATH and background.texture.get_size() == Vector2(1920, 1080)
		and background.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "INTRO-01 · погоджена текстура без розтягування")
	await get_tree().create_timer(0.18).timeout
	var alpha_before := overlay.color.a
	check(alpha_before > 0.0 and alpha_before < 1.0, "INTRO-03 · триває плавна поява")
	click_button(viewport, button)
	check(button.disabled and is_equal_approx(overlay.color.a, alpha_before) and completed.is_empty(),
		"INTRO-04 · ранній клік затемнює з поточної альфи")
	button.pressed.emit()
	await get_tree().create_timer(0.65).timeout
	button.pressed.emit()
	check(completed == [1.0], "INTRO-04 · ранній клік і повторні сигнали дають одне завершення")
	intro.free()

	intro = INTRO.instantiate()
	button = intro.get_node("%ContinueButton")
	overlay = intro.get_node("FadeOverlay")
	completed.clear()
	intro.continue_requested.connect(func() -> void: completed.append(overlay.color.a))
	viewport.add_child(intro)
	await get_tree().create_timer(1.08).timeout
	check(is_zero_approx(overlay.color.a) and not button.disabled and completed.is_empty(),
		"INTRO-03 · після появи екран чекає на гравця")
	await verify_layout_and_copy(viewport, intro, button)
	button.grab_focus()
	var accept := InputEventKey.new()
	accept.keycode = KEY_ENTER
	accept.pressed = true
	viewport.push_input(accept, true)
	var release := accept.duplicate() as InputEventKey
	release.pressed = false
	viewport.push_input(release, true)
	check(button.disabled and completed.is_empty(), "INTRO-04 · Enter на кнопці запускає затемнення")
	await get_tree().create_timer(0.65).timeout
	button.pressed.emit()
	check(completed == [1.0], "INTRO-04 · клавіатура дає одне завершення на чорному кадрі")
	viewport.free()
	Localization.apply_locale(initial_locale)
	print("Вступний екран · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_layout_and_copy(viewport: SubViewport, intro: Control, button: Button) -> void:
	var title: Label = intro.get_node("%Title")
	var subtitle: Label = intro.get_node("%Subtitle")
	var body: Label = intro.get_node("%Body")
	var scroll := body.get_parent() as ScrollContainer
	var shade: ColorRect = intro.get_node("TextShade")
	for locale: String in COPY:
		Localization.apply_locale(locale)
		await get_tree().process_frame
		var expected: Array = COPY[locale]
		check(title.text == expected[0] and subtitle.text == expected[1] and button.text == expected[2]
			and subtitle.get_index() < title.get_index()
			and body.text.split("\n\n").size() == 3 and body.text.ends_with(expected[3]), "INTRO-02 · текст і зміна мови · " + locale)
		for target_size: Vector2i in STANDARD_SIZES:
			viewport.size = target_size
			await settle_layout()
			check(is_equal_approx(shade.position.x / viewport.size.x, 0.55)
				and body.size.y <= scroll.size.y and fits_viewport(button, viewport)
				and scroll.get_global_rect().end.y <= button.get_global_rect().position.y,
				"INTRO-05 · текст і кнопка у %s · %s" % [target_size, locale])
		viewport.size = Vector2i(880, 480)
		await settle_layout()
		check(fits_viewport(button, viewport) and scroll.get_v_scroll_bar().visible
			and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED,
			"INTRO-05 · вузьке вікно прокручує тіло й показує кнопку · " + locale)
		scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)
		await settle_layout()
		check(body.get_global_rect().end.y <= scroll.get_global_rect().end.y and fits_viewport(button, viewport),
			"INTRO-05 · останній абзац досяжний прокруткою · " + locale)
		scroll.scroll_vertical = 0
		viewport.size = STANDARD_SIZES[0]
		await settle_layout()

func fits_viewport(control: Control, viewport: SubViewport) -> bool:
	return Rect2(Vector2.ZERO, Vector2(viewport.size)).encloses(control.get_global_rect())

func settle_layout() -> void:
	for frame in 3:
		await get_tree().process_frame

func click_button(viewport: SubViewport, button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.global_position = event.position
	event.pressed = true
	viewport.push_input(event, true)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	viewport.push_input(release, true)

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
