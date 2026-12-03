extends SceneTree

const Preview := preload("res://game/scenes/the_last_prayer/TheLastPrayerPreview.tscn")
const PreviewController := preload("res://game/scenes/the_last_prayer/TheLastPrayerPreview.gd")
const Prayer := preload("res://game/scenes/the_last_prayer/TheLastPrayer.gd")
const RESOLUTIONS := [
	Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
	Vector2i(1366, 768), Vector2i(1920, 1200), Vector2i(3440, 1440),
]

var _prayer: Prayer
var _viewport: SubViewport
var _output: String
var _failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_output = OS.get_environment("PRAYER_CAPTURE_DIR")
	if _output.is_empty() or not DirAccess.dir_exists_absolute(_output):
		push_error("PRAYER_CAPTURE_DIR має бути наявним каталогом")
		quit(2)
		return
	var preview := Preview.instantiate() as PreviewController
	root.add_child(preview)
	_prayer = preview.get_node("TheLastPrayer")
	_viewport = _prayer.get_node("RenderViewport")
	print("Prayer rendering · ", RenderingServer.get_rendering_device() != null,
		" · ", RenderingServer.get_video_adapter_name())
	match OS.get_environment("PRAYER_QA_TASK"):
		"bench":
			await _benchmark()
		"soak":
			await _soak()
		_:
			_verify_preview_keys(preview)
			await _verify_frames()
			await _verify_gate_atmosphere()
			await _verify_sizes()
	print("The Last Prayer render · failures=", _failures)
	quit(int(_failures > 0))

func _draw(count: int = 2) -> void:
	for frame in count:
		await RenderingServer.frame_post_draw

func _check(condition: bool, message: String) -> void:
	print("PASS " + message if condition else "FAIL " + message)
	if not condition:
		_failures += 1

func _image() -> Image:
	return _viewport.get_texture().get_image()

func _save(image: Image, filename: String) -> void:
	if image.save_png(_output.path_join(filename + ".png")) != OK:
		_check(false, "Збереження " + filename)

func _changed(before: Image, after: Image, area: Rect2i, threshold := 0.018, stride := 2) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y, stride):
		for x in range(area.position.x, area.end.x, stride):
			var a := before.get_pixel(x, y)
			var b := after.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > threshold:
				count += 1
	return count

func _verify_preview_keys(preview: PreviewController) -> void:
	for key: Key in [KEY_2, KEY_3, KEY_1]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		preview._unhandled_key_input(event)
		var expected: StringName = [&"full", &"reduced", &"static"][key - KEY_1]
		_check(_prayer.get_quality_preset() == expected, "T08 · клавіша %s" % OS.get_keycode_string(key))
	var bats := _viewport.get_node("Stage/GateBats") as Node2D
	var was_hidden := not bats.visible
	var toggle_bats := InputEventKey.new()
	toggle_bats.keycode = KEY_V
	toggle_bats.pressed = true
	preview._unhandled_key_input(toggle_bats)
	_check(was_hidden and bats.visible, "Кажани вимкнені при запуску і вмикаються в preview")
	preview._unhandled_key_input(toggle_bats)

func _verify_frames() -> void:
	root.size = Vector2i(1920, 1080)
	await _draw(4)
	await create_timer(1.7).timeout
	await _draw()
	var first := _image()
	_save(first, "full-01")
	await create_timer(2.23).timeout
	await _draw()
	var second := _image()
	_save(second, "full-02")
	_check(_changed(first, second, Rect2i(1780, 490, 175, 100)) > 70, "T06 · полум’я змінює форму")
	_check(_changed(first, second, Rect2i(1829, 409, 112, 133), 0.035) > 5, "T07 · частинки змінюють кадр")
	_check(_changed(first, second, Rect2i(144, 489, 33, 18), 0.048) > 0, "T06 · свічки мерехтять")
	_check(_changed(first, second, Rect2i(515, 106, 151, 35), 0.02) == 0, "T05 · петлі прапора нерухомі")
	_check(_changed(first, second, Rect2i(523, 358, 145, 137), 0.022) > 10, "T05 · край прапора рухається")
	_check(_changed(first, second, Rect2i(1790, 827, 156, 130), 0.04) > 30, "T05 · край плаща рухається")

	_prayer.set_motion_enabled(false)
	await _draw()
	var stopped := _image()
	await _draw(4)
	_check(_changed(stopped, _image(), Rect2i(0, 0, 2048, 1152)) == 0, "T08 · кадр паузи стабільний")
	_prayer.set_effect_enabled(&"gate_probe", true)
	await _draw()
	var gate := _image()
	_save(gate, "gate-probe")
	var opening := Vector2i(1010, 390)
	var iron := Vector2i(1026, 430)
	_check(gate.get_pixelv(opening).g > stopped.get_pixelv(opening).g + 0.1
		and gate.get_pixelv(iron).is_equal_approx(stopped.get_pixelv(iron)), "T03 · ґрати перекривають туман")
	_prayer.set_effect_enabled(&"gate_probe", false)
	_prayer.set_effect_enabled(&"light", false)
	await _draw()
	var unlit := _image()
	_save(unlit, "light-off")
	_check(stopped.get_pixel(1889, 788).r > unlit.get_pixel(1889, 788).r + 0.04
		and stopped.get_pixel(1994, 594).r > unlit.get_pixel(1994, 594).r + 0.03
		and stopped.get_pixel(675, 795).is_equal_approx(unlit.get_pixel(675, 795)), "T04 · жар освітлює підлогу та стіну локально")
	_prayer.set_effect_enabled(&"light", true)
	_prayer.set_quality_preset(&"reduced")
	_prayer.set_motion_enabled(true)
	await create_timer(1.13).timeout
	await _draw()
	_save(_image(), "reduced")
	_prayer.set_quality_preset(&"static")
	await _draw()
	var static_frame := _image()
	_save(static_frame, "static")
	_prayer.set_effect_enabled(&"smoke", false)
	_prayer.set_effect_enabled(&"embers", false)
	await _draw()
	_check(_changed(static_frame, _image(), Rect2i(1730, 300, 318, 301), 0.0) == 0,
		"T08 · static приховує вже випущені частинки")
	_prayer.set_effect_enabled(&"smoke", true)
	_prayer.set_effect_enabled(&"embers", true)

func _verify_gate_atmosphere() -> void:
	var stage := _viewport.get_node("Stage")
	var bats := stage.get_node("GateBats")
	var gate_area := Rect2i(620, 125, 880, 420)
	_prayer.set_quality_preset(&"full")
	_prayer.set_effect_enabled(&"bats", true)
	stage.animation_time = bats.first_pass_delay + 0.5 * bats.flight_duration
	_prayer.set_motion_enabled(false)
	await _draw()
	var with_bats := _image()
	_save(with_bats, "gate-flight")
	_prayer.set_effect_enabled(&"bats", false)
	await _draw()
	var mist := _image()
	_check(_changed(with_bats, mist, gate_area, 0.035) > 20, "Біля брами видно силуети кажанів")
	stage.animation_time += 2.1
	_prayer.set_motion_enabled(false)
	await _draw()
	_check(_changed(mist, _image(), Rect2i(760, 521, 515, 164), 0.025) > 260,
		"Туман помітно зміщується біля брами")
	var return_start: float = bats.first_pass_delay + bats.flight_duration + bats.inter_pass_pause
	await _verify_flock_edges(stage, bats.first_pass_delay, bats.flight_duration, false)
	await _verify_flock_edges(stage, return_start, bats.flight_duration, true)
	var return_pixels := await _flock_pixels_at(stage, return_start + 0.5 * bats.flight_duration,
		gate_area, "return-flight")
	_check(return_pixels > 20, "На жовтій траєкторії видно зграю")
	var adjacent_pose := await _flock_pixels_at(stage, bats.first_pass_delay + 0.5 * bats.flight_duration + 0.09,
		gate_area, "gate-flight-next-pose")
	_check(adjacent_pose > 20, "Силуети лишаються видимі під час змаху крил")
	_prayer.set_effect_enabled(&"bats", true)
	_prayer.set_quality_preset(&"static")

func _verify_flock_edges(stage: Node, first: float, duration: float, returning: bool) -> void:
	var flight_band := Rect2i(0, 0, 2048, 540)
	var top_left := Rect2i(180, 0, 510, 185)
	var top_right := Rect2i(1420, 0, 525, 185)
	var label := "return" if returning else "gate"
	var before_entry := await _flock_pixels_at(stage, first + duration * 0.01, flight_band)
	var entering := await _flock_pixels_at(stage, first + duration * 0.075,
		top_right if returning else top_left, label + "-entry")
	_check(before_entry == 0 and entering > 10,
		"Вхід згори справа" if returning else "Вхід згори зліва")
	var exiting := await _flock_pixels_at(stage, first + duration * 0.9,
		top_left if returning else top_right, label + "-exit")
	var after_exit := await _flock_pixels_at(stage, first + duration * 0.99, flight_band)
	var exit_label := "Вихід згори зліва" if returning else "Вихід згори справа"
	_check(exiting > 10 and after_exit == 0, "%s · пікселі %d → %d" % [exit_label, exiting, after_exit])

func _flock_pixels_at(stage: Node, time: float, area: Rect2i, capture: String = "") -> int:
	stage.animation_time = time
	_prayer.set_effect_enabled(&"bats", true)
	await _draw()
	var with_bats := _image()
	if not capture.is_empty():
		_save(with_bats, capture)
	_prayer.set_effect_enabled(&"bats", false)
	await _draw()
	# Покадрова перевірка силуетів має враховувати вузькі крила між сусідніми пікселями.
	return _changed(with_bats, _image(), area, 0.035, 1)

func _verify_sizes() -> void:
	# Перевіряємо поля самої сцени, незалежно від полів, які малює кореневе вікно Godot.
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	for target in RESOLUTIONS:
		root.size = target
		await _draw(3)
		var screenshot := root.get_texture().get_image()
		var id := "%dx%d" % [target.x, target.y]
		_save(screenshot, "layout-" + id)
		var area := (Vector2(target) - Vector2(2048, 1152) * minf(
			target.x / 2048.0, target.y / 1152.0)) * 0.5
		var backdrop := screenshot.get_pixel(0, int(target.y * 0.5)) if area.x >= 2.0 else screenshot.get_pixel(int(target.x * 0.5), 0)
		var bars_ok := maxf(area.x, area.y) < 2.0 or maxf(backdrop.r, maxf(backdrop.g, backdrop.b)) < 0.055
		_check(screenshot.get_size() == target and _viewport.size == Vector2i(2048, 1152)
			and bars_ok, "T09 · %s · вікно %s · кадр %s · поля %s" % [id, root.size, screenshot.get_size(), area])

func _benchmark() -> void:
	root.size = Vector2i(1920, 1080)
	for profile in [&"full", &"reduced"]:
		_prayer.set_quality_preset(profile)
		await create_timer(4.0).timeout
		var frames := PackedFloat64Array()
		var started := Time.get_ticks_usec()
		var previous := started
		var now := started
		while now - started < 30000000:
			await RenderingServer.frame_post_draw
			now = Time.get_ticks_usec()
			frames.append((now - previous) / 1000.0)
			previous = now
		frames.sort()
		var elapsed := (now - started) / 1000000.0
		var p95 := frames[ceili(frames.size() * 0.95) - 1]
		print("BENCH %s %s frames=%d elapsed=%.2f fps=%.2f p95_ms=%.2f static_mem=%d" % [
			profile, root.size, frames.size(), elapsed, frames.size() / elapsed, p95,
			Performance.get_monitor(Performance.MEMORY_STATIC),
		])

func _soak() -> void:
	root.size = Vector2i(1280, 720)
	Engine.max_fps = 30
	await create_timer(5.0).timeout
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var started := Time.get_ticks_msec()
	for interval in range(1, 11):
		await create_timer(60.0).timeout
		var current := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		print("SOAK minute=%d nodes=%d static_mem=%d" % [
			interval, current, Performance.get_monitor(Performance.MEMORY_STATIC),
		])
		_check(current == nodes, "T11 · вузли на хвилині %d" % interval)
	print("SOAK_SECONDS ", (Time.get_ticks_msec() - started) / 1000.0)
