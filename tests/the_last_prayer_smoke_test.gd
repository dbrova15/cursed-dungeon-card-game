extends SceneTree

const Prayer := preload("res://game/scenes/the_last_prayer/TheLastPrayer.gd")
const Stage := preload("res://game/scenes/the_last_prayer/TheLastPrayerStage.gd")
const Scene := preload("res://game/scenes/the_last_prayer/TheLastPrayer.tscn")
const RUNTIME_DIR := "res://game/assets/art/catacombs/"
const SOURCE_DIR := "res://game/assets/art/the_last_prayer/source/"
const GENERATED_DIR := "res://game/assets/art/the_last_prayer/generated/"
const SOURCE_LAYERS := [
	"knight_body", "knight_cape", "knight_sword", "knight_shadow", "brazier", "brazier_shadow",
	"brazier_coals", "fire", "banner_left", "banner_right",
]
const ASSETS := {
	"background_clean": Vector2i(2048, 1152), "knight_body": Vector2i(3840, 2160),
	"knight_cape": Vector2i(3840, 2160), "knight_sword": Vector2i(3840, 2160),
	"knight_shadow": Vector2i(3840, 2160), "brazier": Vector2i(3840, 2160),
	"brazier_shadow": Vector2i(3840, 2160), "brazier_coals": Vector2i(2048, 1152),
	"fire": Vector2i(2048, 1152), "smoke": Vector2i(512, 512), "ember": Vector2i(128, 128),
	"corruption_fog": Vector2i(1024, 512), "gate_mask": Vector2i(2048, 1152),
	"candle_flame": Vector2i(128, 128), "firelight_mask": Vector2i(2048, 1152),
	"banner_left": Vector2i(2048, 1152), "banner_right": Vector2i(2048, 1152),
}
const SPRITES := {
	"Banners/BannerLeft": ["banner_left", 10], "Banners/BannerRight": ["banner_right", 10],
	"Shadows/BrazierShadow": ["brazier_shadow", 20], "Shadows/KnightShadow": ["knight_shadow", 21],
	"Brazier/Body": ["brazier", 30], "Brazier/Coals": ["brazier_coals", 31],
	"Brazier/Fire": ["fire", 32], "Brazier/FrontRim": ["brazier_front_rim", 33],
	"Knight/Sword": ["knight_sword", 40], "Knight/Body": ["knight_body", 41], "Knight/Cape": ["knight_cape", 42],
}

var _checks: Dictionary[String, bool] = {}
var _failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(id: String, condition: bool) -> void:
	if _checks.has(id):
		push_error("Повтор перевірки " + id)
		_failures += 1
		return
	_checks[id] = condition
	if not condition:
		_failures += 1
		push_error("The Last Prayer · " + id)

func _frames(count: int) -> void:
	for index in count:
		await process_frame

func _verify_assets() -> void:
	for key: String in ASSETS:
		var directory := SOURCE_DIR if key in SOURCE_LAYERS else RUNTIME_DIR
		var path := directory + key + ".png"
		var texture := load(path) as Texture2D
		_check("Розмір " + key, texture != null and Vector2i(texture.get_size()) == ASSETS[key])
		var original := Image.load_from_file(ProjectSettings.globalize_path(path))
		var alpha_required := key != "background_clean" and not key.ends_with("_mask")
		_check("Формат " + key, original != null and original.detect_alpha() == (
			Image.ALPHA_BLEND if alpha_required else Image.ALPHA_NONE
		))
		if key.ends_with("_mask"):
			_check("Grayscale " + key, original != null and original.get_format() == Image.FORMAT_L8)

func _verify_scene(viewport: SubViewport, display: TextureRect, stage: Stage) -> void:
	_check("Дизайн viewport", viewport.size == Vector2i(2048, 1152)
		and viewport.disable_3d and viewport.gui_disable_input)
	_check("Пропорційна TextureRect", display.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		and display.expand_mode == TextureRect.EXPAND_IGNORE_SIZE and display.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_check("Є дев'ять свічок", stage.get_node("Candles").get_child_count() == 9)
	_check("Позаду ґрат застосовано маску", stage.get_node("FogBehindGate").material.get_shader_parameter(&"behind_gate"))
	_check("Перед ґратами маска не потрібна", not stage.get_node("FogAtGate").material.get_shader_parameter(&"behind_gate"))
	_check("Проба маски вимкнена", not stage.get_node("GateProbe").visible)
	for key: String in SPRITES:
		var sprite := stage.get_node(key) as Sprite2D
		var spec: Array = SPRITES[key]
		_check("Спрайт " + key, sprite != null and not sprite.centered and not sprite.z_as_relative
			and sprite.z_index == spec[1] and sprite.texture.resource_path == GENERATED_DIR + spec[0] + ".png")

func _verify_lifecycle(prayer: Prayer, viewport: SubViewport, stage: Stage) -> void:
	var smoke := stage.get_node("Brazier/Particles/Smoke") as GPUParticles2D
	var ember := stage.get_node("Brazier/Particles/Embers") as GPUParticles2D
	var nodes := root.get_child_count()
	await _frames(4)
	_check("Full за замовчуванням", prayer.get_quality_preset() == &"full"
		and viewport.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE and smoke.emitting and ember.emitting)
	_check("Фаза змінюється", stage.animation_time > 0.0)
	prayer.set_motion_enabled(false)
	var frozen := stage.animation_time
	await _frames(4)
	_check("Локальна пауза", not paused and stage.animation_time == frozen and smoke.speed_scale == 0.0 and ember.speed_scale == 0.0)
	prayer.set_motion_enabled(true)
	await _frames(3)
	_check("Resume", stage.animation_time > frozen and smoke.speed_scale == 1.0)
	prayer.set_quality_preset(&"reduced")
	_check("Reduced обмежує емісію", is_equal_approx(smoke.amount_ratio, 0.41) and smoke.amount == 16 and ember.amount == 15)
	prayer.set_quality_preset(&"unknown")
	_check("Невідомий профіль", prayer.get_quality_preset() == &"reduced")
	prayer.set_quality_preset(&"static")
	frozen = stage.animation_time
	await _frames(4)
	_check("Static", frozen == stage.animation_time and smoke.amount_ratio == 0.0 and not smoke.emitting
		and not smoke.is_visible_in_tree() and not ember.is_visible_in_tree()
		and stage.get_node("Brazier/Fire").visible)
	prayer.set_quality_preset(&"full")
	_check("Full повертає частинки", smoke.is_visible_in_tree() and ember.is_visible_in_tree())
	prayer.hide()
	frozen = stage.animation_time
	await _frames(3)
	_check("Hide зупиняє viewport", viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED
		and stage.animation_time == frozen and ember.speed_scale == 0.0)
	prayer.show()
	_check("Show повертає viewport", viewport.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE)
	prayer.set_active(false)
	_check("Deactivate", viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and not stage.is_processing())
	prayer.set_active(true)
	_check("Activate без перепобудови", root.get_child_count() == nodes and stage.is_processing()
		and stage.get_node("Brazier/Particles").get_child_count() == 2)
	prayer.set_effect_enabled(&"cape", false)
	_check("Незалежний перемикач", not stage.get_node("Knight/Cape").visible and stage.get_node("Knight/Body").visible)
	prayer.set_effect_enabled(&"cape", true)

func _verify_bat_flights(prayer: Prayer, stage: Stage) -> void:
	var bats := stage.get_node("GateBats")
	var flock := bats.get_node("Flock") as Node2D
	var members := flock.get_children()
	_check("У зграї дев'ять кажанів під одним вузлом", members.size() == 9)
	stage.animation_time = 0.0
	prayer.set_motion_enabled(false)
	_check("Кажани приховані до прольоту", not flock.is_visible_in_tree())
	stage.animation_time = bats.first_pass_delay + 0.03
	prayer.set_motion_enabled(false)
	_check("Уся зграя заходить згори зліва", flock.global_position.x < stage.get_viewport_rect().get_center().x
		and members.all(func(bat: Node2D) -> bool: return bat.is_visible_in_tree() and bat.global_position.y < -15.0))
	stage.animation_time = bats.first_pass_delay + bats.flight_duration * 0.5
	prayer.set_motion_enabled(false)
	_check("Усі дев'ятеро перетинають кадр", members.all(func(bat: Node2D) -> bool:
		return bat.is_visible_in_tree() and stage.get_viewport_rect().has_point(bat.global_position)))
	prayer.set_quality_preset(&"static")
	_check("Static приховує кажанів під час прольоту", not flock.is_visible_in_tree())
	prayer.set_quality_preset(&"full")
	var flight_end: float = bats.first_pass_delay + bats.flight_duration
	stage.animation_time = flight_end - 0.03
	prayer.set_motion_enabled(false)
	_check("Уся зграя вилітає згори справа", flock.global_position.x > stage.get_viewport_rect().get_center().x
		and members.all(func(bat: Node2D) -> bool: return bat.is_visible_in_tree() and bat.global_position.y < -15.0))
	stage.animation_time = flight_end + 0.5
	prayer.set_motion_enabled(false)
	_check("Між прольотами кадр порожній", not flock.is_visible_in_tree())

func _verify_flock_shape(prayer: Prayer, stage: Stage) -> void:
	var bats := stage.get_node("GateBats")
	var flock := bats.get_node("Flock") as Node2D
	var members := flock.get_children()
	var near := flock.get_node("Near") as Node2D
	var middle := flock.get_node("Middle") as Node2D
	var smallest_gap := INF
	var largest_gap := 0.0
	var farthest_center := 0.0
	var shortest_span := INF
	var longest_span := 0.0
	for sample_index in range(1, 32):
		stage.animation_time = bats.first_pass_delay + bats.flight_duration * sample_index / 32.0
		prayer.set_motion_enabled(false)
		var center := Vector2.ZERO
		for i in members.size():
			center += members[i].position
			for j in range(i + 1, members.size()):
				var gap: float = members[i].position.distance_to(members[j].position)
				smallest_gap = minf(gap, smallest_gap)
				largest_gap = maxf(gap, largest_gap)
		farthest_center = maxf(farthest_center, center.length() / members.size())
		var span := near.position.distance_to(middle.position)
		shortest_span = minf(shortest_span, span)
		longest_span = maxf(longest_span, span)
	_check("Зграя тримається разом зі спільним центром", largest_gap < 110.0 and farthest_center < 0.01)
	_check("Кажани тримають дистанцію й змінюють форму зграї (%.1f–%.1f px)" % [smallest_gap, largest_gap],
		smallest_gap > 24.0 and longest_span - shortest_span > 8.0)

func _verify_flock_chases(prayer: Prayer, stage: Stage) -> void:
	var bats := stage.get_node("GateBats")
	var flock := bats.get_node("Flock") as Node2D
	var near := flock.get_node("Near") as Node2D
	var middle := flock.get_node("Middle") as Node2D
	var side_a := flock.get_node("High") as Node2D
	var side_b := flock.get_node("LeadingLower") as Node2D
	stage.animation_time = bats.first_pass_delay + 0.0001
	prayer.set_motion_enabled(false)
	var initial_order := near.position.x - middle.position.x
	var outbound_axis := side_a.position - side_b.position
	stage.animation_time = bats.first_pass_delay + bats.chase_interval - 0.002
	prayer.set_motion_enabled(false)
	var before_swap := near.position
	stage.animation_time += 0.004
	prayer.set_motion_enabled(false)
	_check("Двоє кажанів міняються місцями всередині зграї", initial_order > 18.0 and middle.position.x - near.position.x > 18.0)
	_check("На стику двох обгонів позиція плавна", near.position.distance_to(before_swap) < 2.0)
	stage.animation_time = bats.first_pass_delay + bats.flight_duration + bats.inter_pass_pause + 0.0001
	prayer.set_motion_enabled(false)
	_check("Орієнтація зграї не залежить від напрямку маршруту",
		absf(flock.global_rotation) < 0.001 and (side_a.position - side_b.position).distance_to(outbound_axis) < 0.1)

func _verify_wing_animation(prayer: Prayer, stage: Stage) -> void:
	var bats := stage.get_node("GateBats")
	var left := bats.get_node("Flock/Near/Wings/Left") as Polygon2D
	var right := bats.get_node("Flock/Near/Wings/Right") as Polygon2D
	var other := bats.get_node("Flock/Far/Wings/Right") as Polygon2D
	var narrowest := INF
	var widest := 0.0
	var largest_stroke := 0.0
	var largest_asymmetry := 0.0
	var largest_phase_difference := 0.0
	for index in range(24):
		stage.animation_time = bats.first_pass_delay + 1.5 + float(index) / 18.0
		prayer.set_motion_enabled(false)
		narrowest = minf(narrowest, left.scale.x + right.scale.x)
		widest = maxf(widest, left.scale.x + right.scale.x)
		largest_stroke = maxf(largest_stroke, absf(right.rotation))
		largest_asymmetry = maxf(largest_asymmetry, absf(left.scale.x - right.scale.x))
		largest_phase_difference = maxf(largest_phase_difference, absf(right.rotation - other.rotation))
	_check("Крила згинаються й розгортаються", widest - narrowest > 0.35 and largest_stroke > 0.35)
	_check("Крен змінює профіль крил, а змахи не синхронні", largest_asymmetry > 0.1 and largest_phase_difference > 0.3)

func _verify_bat_return(prayer: Prayer, stage: Stage) -> void:
	var bats := stage.get_node("GateBats")
	var flock := bats.get_node("Flock") as Node2D
	var period: float = bats.flight_duration + bats.inter_pass_pause
	var return_start: float = bats.first_pass_delay + period
	var midflight: float = bats.flight_duration * 0.5
	stage.animation_time = bats.first_pass_delay + midflight
	prayer.set_motion_enabled(false)
	var outbound_center := flock.position
	stage.animation_time = return_start + 0.03
	prayer.set_motion_enabled(false)
	_check("Зворотний проліт починається згори справа", flock.is_visible_in_tree()
		and flock.global_position.y < -40.0 and flock.global_position.x > stage.get_viewport_rect().get_center().x)
	stage.animation_time = return_start + midflight
	prayer.set_motion_enabled(false)
	var return_center := flock.position
	stage.animation_time += 0.3
	prayer.set_motion_enabled(false)
	_check("Зворотний проліт прямує ліворуч іншою кривою", flock.position.x < return_center.x
		and return_center.distance_to(outbound_center) > 60.0)
	stage.animation_time = return_start + bats.flight_duration - 0.03
	prayer.set_motion_enabled(false)
	_check("Зворотний проліт завершується згори зліва", flock.is_visible_in_tree()
		and flock.global_position.y < -40.0 and flock.global_position.x < stage.get_viewport_rect().get_center().x)
	stage.animation_time = return_start + period + midflight
	prayer.set_motion_enabled(false)
	_check("Після зворотного прольоту повторюється перший маршрут", flock.position.is_equal_approx(outbound_center))
	var outbound := (bats.get_node("Outbound") as Path2D).curve
	var inbound := (bats.get_node("Return") as Path2D).curve
	var red_trough := Vector2(1421.0, 391.0)
	var yellow_trough := Vector2(1094.0, 466.0)
	_check("Дуги збігаються з орієнтирами ескізу", outbound.get_closest_point(red_trough).distance_to(red_trough) < 5.0
		and inbound.get_closest_point(yellow_trough).distance_to(yellow_trough) < 5.0)
	var outbound_turn := _sharpest_flock_turn(outbound)
	var inbound_turn := _sharpest_flock_turn(inbound)
	_check("Плавність поворотів червоної і жовтої кривих (%.1f° / %.1f°)" % [outbound_turn, inbound_turn],
		outbound_turn < 13.0 and inbound_turn < 29.0)

func _sharpest_flock_turn(curve: Curve2D) -> float:
	const TURN_SAMPLE := 18
	var sharpest := 0.0
	for sample_distance in range(TURN_SAMPLE, int(curve.get_baked_length()) - TURN_SAMPLE, 3):
		var previous := curve.sample_baked(sample_distance - TURN_SAMPLE, true)
		var point := curve.sample_baked(sample_distance, true)
		var next := curve.sample_baked(sample_distance + TURN_SAMPLE, true)
		sharpest = maxf(sharpest, absf((point - previous).angle_to(next - point)))
	return rad_to_deg(sharpest)

func _verify_animation_rates(prayer: Prayer, stage: Stage) -> void:
	stage.animation_time = 2.0
	prayer.set_motion_enabled(false)
	var fire := stage.get_node("Brazier/Fire").material as ShaderMaterial
	var cape := stage.get_node("Knight/Cape").material as ShaderMaterial
	var banner := stage.get_node("Banners/BannerLeft").material as ShaderMaterial
	var fog := stage.get_node("FogAtGate").material as ShaderMaterial
	_check("Фаза вогню прискорена на 60%", is_equal_approx(fire.get_shader_parameter(&"animation_time"), 3.2))
	_check("Фаза плаща прискорена на 60%", is_equal_approx(cape.get_shader_parameter(&"animation_time"), 3.2))
	_check("Прапори й туман мають звичний темп", is_equal_approx(banner.get_shader_parameter(&"animation_time"), 2.0)
		and is_equal_approx(fog.get_shader_parameter(&"animation_time"), 2.0))

func _run() -> void:
	_verify_assets()
	var prayer := Scene.instantiate() as Prayer
	root.add_child(prayer)
	var viewport := prayer.get_node("RenderViewport") as SubViewport
	var stage := viewport.get_node("Stage") as Stage
	var display := prayer.get_node("Display") as TextureRect
	_verify_scene(viewport, display, stage)
	await _verify_lifecycle(prayer, viewport, stage)
	_check("Кажани вимкнені за замовчуванням", not stage.get_node("GateBats").visible)
	prayer.set_effect_enabled(&"bats", true)
	_verify_bat_flights(prayer, stage)
	_verify_flock_shape(prayer, stage)
	_verify_flock_chases(prayer, stage)
	_verify_wing_animation(prayer, stage)
	_verify_bat_return(prayer, stage)
	_verify_animation_rates(prayer, stage)
	prayer.queue_free()
	await _frames(2)
	var baseline := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for index in 10:
		var fresh := Scene.instantiate() as Prayer
		fresh.set_quality_preset(&"static")
		root.add_child(fresh)
		await _frames(1)
		_check("Повторна інстанціація %d" % index, fresh.get_quality_preset() == &"static" and fresh.is_inside_tree())
		fresh.queue_free()
		await _frames(2)
	_check("Вузли після десяти звільнень", Performance.get_monitor(Performance.OBJECT_NODE_COUNT) == baseline)
	print("The Last Prayer · перевірок %d · помилок %d" % [_checks.size(), _failures])
	quit(int(_failures != 0))
