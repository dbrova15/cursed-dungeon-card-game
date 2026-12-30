extends RefCounted

const SHADOW := Color("140e0b")
const BLOOD := Color("952e24")
const HIGHLIGHT := Color("fff3d4")
# Центр і радіус обода на ілюстрації «Захист», у пікселях оригіналу.
const SHIELD_CENTER := Vector2(196.5, 150.0)
const SHIELD_RADIUS := 133.0
const RIM_SEGMENTS := 48
const CUT_SEGMENTS := 14
const STEP_CONTACT_UV := Vector2(0.60, 0.77)
const STEP_DUST_COUNT := 7

var canvas: CanvasItem

func _init(surface: CanvasItem) -> void:
	canvas = surface

func edge(rect: Rect2, time: float, metal: Color, right: bool) -> void:
	if time <= 0.0 or time >= 1.0:
		return
	var x := rect.end.x - 1.5 if right else rect.position.x + 1.5
	var center := Vector2(x, rect.position.y + rect.size.y * lerpf(0.18, 0.82, time))
	var shine := sin(time * PI)
	var length := rect.size.y * 0.31 * shine
	var tip := Vector2(0.0, length)
	_taper(center - tip, center + tip, 7.0, Color(metal, shine * 0.38))
	_taper(center - tip, center + tip, 2.7, Color(metal, shine))
	_taper(center - tip * 0.48, center + tip * 0.48, 0.9, Color(HIGHLIGHT, shine))
	_taper(center - Vector2(7, 3), center + Vector2(7, 3), 1.0, Color(HIGHLIGHT, shine))

func medallion(rect: Rect2, time: float, metal: Color) -> void:
	if time <= 0.0 or time >= 1.0:
		return
	var center := rect.position + rect.size * Vector2(0.39, 0.52)
	var radius := rect.size.y * 0.22
	var angle := lerpf(-2.9, 0.1, time)
	var shine := sin(time * PI)
	canvas.draw_arc(center, radius, angle - 0.62, angle + 0.62, 12, Color(metal, 0.54 * shine), 4.0, true)
	canvas.draw_arc(center, radius, angle - 0.4, angle + 0.4, 10, Color(HIGHLIGHT, shine), 1.5, true)

func rim(rect: Rect2, time: float, metal: Color) -> void:
	if time <= 0.0 or time >= 1.0 or not rect.has_area():
		return
	var shine := sin(PI * time)
	var radius := minf(rect.size.y * 0.65, 21.0)
	var center := rect.position + Vector2(radius * 0.9, rect.size.y * 0.53)
	var angle := lerpf(-2.78, -1.32, time)
	canvas.draw_arc(center, radius, angle - 0.62, angle + 0.62, 14, Color(SHADOW, shine * 0.76), 4.6, true)
	canvas.draw_arc(center, radius, angle - 0.59, angle + 0.59, 14, Color(metal, shine), 2.5, true)
	canvas.draw_arc(center, radius - 0.75, angle - 0.24, angle + 0.24, 9, Color(HIGHLIGHT, shine), 1.2, true)

func energy_glint(rect: Rect2, time: float, metal: Color) -> void:
	if time <= 0.0 or time >= 1.0:
		return
	var width := minf(rect.size.x, 78.0)
	var center := rect.position + Vector2(width * lerpf(0.25, 0.75, time), rect.size.y)
	var shine := sin(PI * time)
	var span := Vector2(width * 0.29 * shine, 0.0)
	_taper(center - span, center + span, 2.6, Color(metal, 0.32 * shine))
	_taper(center - span, center + span, 0.8, Color(HIGHLIGHT, shine))

func footfall(rect: Rect2, time: float, dust: Color) -> void:
	var origin := rect.position + rect.size * STEP_CONTACT_UV
	var scale := rect.size.y / 74.0
	var contact := 1.0 - smoothstep(0.12, 0.62, time)
	var shadow_span := Vector2(12.0, 1.0) * scale
	_taper(origin - shadow_span, origin + shadow_span, 2.3 * scale, Color(SHADOW, 0.72 * contact))
	# Кам'яна крихта розсипається вздовж підлоги й осідає біля підошви.
	for index in STEP_DUST_COUNT:
		var age := time - float(index % 3) * 0.028
		if age <= 0.0 or age >= 1.0:
			continue
		var side := -1.0 if index % 2 == 0 else 1.0
		var spread := 9.0 + float((index * 7) % 13)
		var lift := 4.0 + float(index % 4)
		var travel := Vector2(side * (2.5 + spread * age), -lift * 4.0 * age * (1.0 - age))
		var point := origin + scale * travel
		var opacity := smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.28, 0.96, age))
		if index % 3 == 0:
			var radius := scale * lerpf(3.0, 9.0, age)
			canvas.draw_set_transform(point, side * -0.08, Vector2(1.0, 0.32))
			canvas.draw_circle(Vector2.ZERO, radius, Color(dust, 0.19 * opacity), true, -1.0, true)
			canvas.draw_circle(Vector2(-side * radius * 0.38, 0.0), radius * 0.66,
				Color(dust, 0.25 * opacity), true, -1.0, true)
			canvas.draw_set_transform(Vector2.ZERO)
		canvas.draw_line(point, point + Vector2(side * (1.8 + float(index % 2)), 0.8) * scale,
			Color(dust, opacity * 0.86), 1.0, true)

func shield(texture: Texture2D, seam: Vector2, height: float, ready: float,
		time: float, slipped: bool, metal: Color, struck := false, rim_flash := 0.0) -> void:
	if texture == null or ready <= 0.0:
		return
	var brace := 1.0 - pow(1.0 - ready, 3.0)
	var recoil := sin(minf(time * 1.9, 1.0) * PI) if struck else 0.0
	var slip := smoothstep(0.16, 0.75, time) if slipped else 0.0
	var opacity := brace * (1.0 - smoothstep(0.60, 1.0, time))
	var offset := Vector2(-0.22 * (1.0 - brace) - 0.12 * recoil - 0.09 * slip, 0.2 * (1.0 - brace) + 0.16 * slip)
	var center := seam + offset * height
	var radius := height * (0.35 + 0.11 * brace)
	var tilt := 0.13 - 0.25 * recoil - 0.46 * slip
	var scale := Vector2(0.46 + 0.24 * brace - 0.1 * recoil, 1.0)
	canvas.draw_set_transform(center, tilt, scale)
	canvas.draw_circle(Vector2(-3, 3), radius + 3.0, Color(SHADOW, 0.65 * opacity), true, -1.0, true)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in RIM_SEGMENTS:
		var normal := Vector2.from_angle(i * TAU / RIM_SEGMENTS)
		points.append(normal * radius)
		uvs.append((SHIELD_CENTER + normal * SHIELD_RADIUS) / texture.get_size())
	canvas.draw_polygon(points, PackedColorArray([Color(Color.WHITE, opacity)]), uvs, texture)
	canvas.draw_arc(Vector2.ZERO, radius, -1.42, 0.54, 22, Color(metal, opacity * 0.84), 1.8, true)
	if rim_flash > 0.0:
		var flash := opacity * rim_flash
		canvas.draw_arc(Vector2.ZERO, radius, -1.45, 1.10, 24, Color(SHADOW, flash * 0.80), 5.8, true)
		canvas.draw_arc(Vector2.ZERO, radius, -1.39, 1.04, 24, Color(HIGHLIGHT, flash), 3.2, true)
	var glint := -1.32 + 0.78 * brace + 0.9 * time
	canvas.draw_arc(Vector2.ZERO, radius - 1.5, glint - 0.28, glint + 0.28, 10, Color(HIGHLIGHT, opacity), 2.2, true)
	canvas.draw_set_transform(Vector2.ZERO)

func cut(rect: Rect2, direction: Vector2, time: float, heavy: bool, hit: bool, metal: Color) -> void:
	var axis := direction.normalized()
	var extent := rect.size.x * (0.70 if heavy else 0.57)
	var center := rect.get_center()
	var start := center - axis * extent
	var end := center + axis * extent
	var front := 0.32 + 0.68 * smoothstep(0.0, 0.40, time)
	var tail := smoothstep(0.25, 0.98, time)
	var width := (5.2 if heavy else 3.8) * (1.0 - smoothstep(0.34, 0.94, time))
	# Прямий укол проходить уздовж осі клинка. У рубаного удару є дуга.
	var bend := 0.0 if absf(axis.y) < 0.25 else rect.size.y * 0.14
	canvas.draw_set_transform(start, axis.angle())
	var length := start.distance_to(end)
	if hit:
		var opacity := 1.0 - smoothstep(0.48, 1.0, time)
		_blade(length, bend, 0.0, front, 3.0, Color(SHADOW, opacity))
		_blade(length, bend, 0.0, front, 1.4, Color(BLOOD, opacity))
	# Відбиття сталі має одну гостру крайку й м’який шлейф з боку замаху.
	_blade(length, bend + width * 0.6, tail, front, width * 1.6, Color(metal, 0.30))
	_blade(length, bend, tail, front, width * 0.8, metal)
	_blade(length, bend - width * 0.4, tail, front, width * 0.31, HIGHLIGHT)
	canvas.draw_set_transform(Vector2.ZERO)

func _blade(length: float, bend: float, tail: float, front: float, width: float, tint: Color) -> void:
	if width < 0.1 or length * (front - tail) < 1.0:
		return
	var points := PackedVector2Array()
	points.resize(CUT_SEGMENTS * 2)
	for i in CUT_SEGMENTS + 1:
		var fraction := float(i) / CUT_SEGMENTS
		var t := lerpf(tail, front, fraction)
		var point := Vector2(length * t, 4.0 * t * (1.0 - t) * bend)
		var offset := Vector2.DOWN * width * sin(PI * fraction)
		points[i] = point - offset
		if i > 0 and i < CUT_SEGMENTS:
			points[points.size() - i] = point + offset
	canvas.draw_colored_polygon(points, tint)

func parry(rect: Rect2, time: float, metal: Color) -> void:
	var span := rect.size * Vector2(0.46, 0.45)
	var center := rect.get_center()
	var knock := smoothstep(0.30, 0.93, time) * rect.size.y * 0.34
	var start := center - span + Vector2(knock, -knock)
	var end := center + span + Vector2(0.0, -knock)
	var fade := 1.0 - smoothstep(0.35, 0.85, time)
	_taper(start, end, 5.0, Color(SHADOW, fade))
	_taper(start, end, 3.0, Color(metal, fade))
	_taper(start + Vector2(1, -1), end, 1.2, Color(HIGHLIGHT, fade))

func wound(center: Vector2, height: float, time: float) -> void:
	if time < 0.0:
		return
	var span := Vector2(-0.38, 0.46) * height
	var end := center + span * smoothstep(0.0, 0.33, time)
	var fade := 1.0 - smoothstep(0.49, 1.0, time)
	_taper(center - span, end, 6.0, Color(SHADOW, fade * 0.68))
	_taper(center - span, end, 3.7, Color(BLOOD, fade))
	_taper(center - span, end, 1.0, Color("f39972", fade))

func sparks(origin: Vector2, time: float, count: int, metal: Color) -> void:
	# Фіксований розліт не витрачає випадкові числа забігу.
	for i in count:
		var age := time - (i % 4) * 0.018
		if age <= 0.0:
			continue
		var angle := -2.9 + fmod(i * 2.4, 5.1)
		var velocity := Vector2.from_angle(angle) * (35.0 + (i * 23) % 57)
		var point := origin + velocity * age + Vector2.DOWN * 54.0 * age * age
		var tail := point - (velocity + Vector2.DOWN * 108.0 * age) * 0.16
		var fade := 1.0 - smoothstep(0.22, 0.96, age)
		var tint := HIGHLIGHT.lerp(metal, age * 0.9)
		_taper(tail, point, 2.4, Color(metal, fade * 0.26))
		canvas.draw_line(tail.lerp(point, 0.35), point, Color(tint, fade), 1.45, true)

func _taper(start: Vector2, end: Vector2, width: float, tint: Color) -> void:
	if width < 0.08 or start.distance_squared_to(end) < 0.1:
		return
	var middle := start.lerp(end, 0.56)
	var side := start.direction_to(end).orthogonal() * width
	canvas.draw_colored_polygon(PackedVector2Array([start, middle + side, end, middle - side]), tint)
