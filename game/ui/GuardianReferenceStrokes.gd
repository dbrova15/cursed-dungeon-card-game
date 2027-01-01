extends RefCounted

const STEEL_SHADOW := Color("201915")
const BLOOD := Color("8c342c")
const BLOOD_GLINT := Color("ae6658")

var canvas: CanvasItem

func _init(surface: CanvasItem) -> void:
	canvas = surface

func shield(texture: Texture2D, seam: Vector2, height: float, ready: float, time: float,
		pivot: Vector2, rim_uv: Vector2, struck: bool, slipped: bool, steel: Color, rim_flash := 0.0) -> Vector2:
	var brace := 1.0 - pow(1.0 - ready, 3.0)
	var opacity := brace * (1.0 - smoothstep(0.57, 1.0, time))
	var kick := sin(smoothstep(0.0, 0.49, time) * PI) if struck else 0.0
	var slip := smoothstep(0.12, 0.8, time) if slipped else 0.0
	var offset := Vector2(-0.24 * (1.0 - brace) - 0.12 * kick - 0.10 * slip,
		0.15 * (1.0 - brace) + 0.14 * slip)
	var tilt := 0.08 - 0.12 * kick - 0.36 * slip
	var extent := Vector2(texture.get_width() / float(texture.get_height()), 1.0) * height
	var anchor := seam + offset * height
	canvas.draw_set_transform(anchor + Vector2(-2.0, 3.0), tilt)
	canvas.draw_texture_rect(texture, Rect2(-pivot * extent, extent), false, Color(STEEL_SHADOW, opacity * 0.64))
	canvas.draw_set_transform(anchor, tilt)
	canvas.draw_texture_rect(texture, Rect2(-pivot * extent, extent), false, Color(Color.WHITE, opacity))
	var point := (rim_uv - pivot) * extent
	if struck:
		var strength := opacity * (1.0 - smoothstep(0.06, 0.36, time))
		canvas.draw_line(point + Vector2(-3, -14), point + Vector2(3, 9), Color(steel, strength * 0.34), 4.0, true)
		canvas.draw_line(point + Vector2(-2, -9), point + Vector2(2, 5), Color(steel.lightened(0.5), strength), 1.4, true)
	if rim_flash > 0.0:
		var flash := Color(steel.lightened(0.62), rim_flash * opacity)
		var arc := PackedVector2Array()
		var ellipse := extent * Vector2(0.338, 0.43)
		var center := (Vector2(0.52, 0.50) - pivot) * extent
		for i in 19:
			var angle := lerpf(-1.43, 1.30, float(i) / 18.0)
			arc.append(center + Vector2.from_angle(angle) * ellipse)
		canvas.draw_polyline(arc, Color(STEEL_SHADOW, flash.a * 0.84), 5.5, true)
		canvas.draw_polyline(arc, flash, 2.9, true)
	canvas.draw_set_transform(Vector2.ZERO)
	return anchor + point.rotated(tilt)

func spray(origin: Vector2, time: float, height: float, left: bool) -> void:
	if time <= 0.0 or time >= 1.0:
		return
	var sign_x := -1.0 if left else 1.0
	for index in 8:
		var age := time - float(index % 3) * 0.048
		if age <= 0.0:
			continue
		var speed := (0.15 + 0.033 * float((index * 5) % 8)) * height
		var velocity := Vector2(sign_x * speed, -(0.32 - float(index % 5) * 0.094) * height)
		var point := origin + velocity * age + Vector2.DOWN * height * 0.45 * age * age
		var tail := point - velocity * lerpf(0.17, 0.025, age)
		var fade := 1.0 - smoothstep(0.21, 0.91, age)
		canvas.draw_line(tail, point, Color(BLOOD, fade * 0.93), 1.2 + float(index % 3) * 0.78, true)
		if index % 3 == 0:
			canvas.draw_circle(point, 1.15, Color(BLOOD_GLINT, fade * 0.82), true, -1.0, true)

func grit(origin: Vector2, time: float, tint: Color, strength: float, height: float, finishing: bool) -> void:
	if time <= 0.0 or time >= 1.0 or strength == 0.0:
		return
	var count := 20 if finishing else 8
	var reach := 2.34 if finishing else 0.89
	for index in count:
		var age := time - float(index % 5) * 0.038
		if age <= 0.0:
			continue
		var side := -1.0 if index % 2 == 0 else 1.0
		var speed := height * reach * (0.28 + float((index * 7) % 13) * 0.046)
		var lift := height * (0.05 + float(index % 4) * 0.025)
		var drift := smoothstep(0.0, 1.0, age)
		var point := origin + Vector2(side * speed * drift, -lift * 4.0 * age * (1.0 - age))
		var opacity := strength * smoothstep(0.0, 0.17, age) * (1.0 - smoothstep(0.48, 0.98, age))
		var radius := height * lerpf(0.039, 0.16, age)
		if finishing:
			point.y += float(index % 7 - 3) * 2.6
			radius *= 1.2 + float(index % 4) * 0.33
		_draw_dust(point, radius, tint, opacity, side, index)

func _draw_dust(point: Vector2, radius: float, tint: Color, opacity: float, side: float, index: int) -> void:
	canvas.draw_set_transform(point, -0.11 * side, Vector2(1.0, 0.27))
	canvas.draw_circle(Vector2.ZERO, radius, Color(tint.darkened(0.26), opacity * 0.31), true, -1.0, true)
	canvas.draw_circle(Vector2(-0.35, -0.32) * radius, radius * 0.68, Color(tint, opacity * 0.40), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	if index % 3 == 0:
		canvas.draw_line(point, point + Vector2(3.0 * side, 0.6), Color(tint.lightened(0.24), opacity), 1.2, true)
