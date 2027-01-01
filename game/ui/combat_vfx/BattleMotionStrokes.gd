extends RefCounted

const Motion := preload("res://game/ui/combat_vfx/BattleMotion.gd")
const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const Marks := preload("res://game/ui/GuardianReferenceStrokes.gd")
const Forms := Motion.Form

var canvas: CanvasItem
var impacts: Impacts
var marks: Marks

func _init(surface: CanvasItem, shield_style: Impacts.ShieldStyle = null) -> void:
	canvas = surface
	impacts = Impacts.new(surface, shield_style)
	marks = Marks.new(surface)

func play(profile: Motion, rect: Rect2, time: float, boost: float, wounded: bool, mirror := 1.0) -> void:
	if profile == null or time <= 0.0 or time >= 1.0 or not rect.has_area():
		return
	var axis := (profile.axis * Vector2(1.0, mirror)).normalized()
	var force := profile.force * boost
	var metal := profile.tint
	var center := rect.get_center()
	match profile.form:
		Forms.SLASH, Forms.THRUST:
			var blade := rect.grow((force - 1.0) * 9.0)
			impacts.cut(blade, axis, time, force > 1.15, wounded, metal)
		Forms.BASH:
			var hit := center + axis * rect.size.x * 0.18
			impacts.sparks(hit, time, int(7.0 * force), metal)
			marks.grit(rect.position + rect.size * Vector2(0.56, 0.92), time, metal, 0.52, rect.size.y, false)
			_fan(hit, axis, rect.size.y * 0.36 * force, time, metal)
		Forms.GUARD:
			_fan(center - axis * 6.0, axis, rect.size.y * 0.40 * force, time, metal)
		Forms.STEP:
			var shifted := Rect2(rect.position + axis * time * 12.0 * force, rect.size)
			impacts.footfall(shifted, time, metal)
		Forms.CHAIN:
			_chain(center - axis * rect.size.x * 0.45, axis, rect.size.y * force, time, metal)
		Forms.FANG:
			_fangs(center, axis, rect.size.y * force, time, metal)
		Forms.MIST:
			_mist(center, axis, rect.size.y * force, time, metal)
		Forms.BONE:
			_chips(center, axis, rect.size.y * force, time, metal)
		Forms.HEX:
			_fan(center, axis, rect.size.y * 0.51 * force, time, metal)
			_mist(center, axis, rect.size.y * force * 0.72, time, metal)

func _fan(center: Vector2, axis: Vector2, radius: float, time: float, tint: Color) -> void:
	var opacity := sin(PI * time)
	var sweep := lerpf(0.17, 1.05, smoothstep(0.02, 0.72, time))
	var angle := axis.angle()
	var edge := radius * lerpf(0.70, 1.05, time)
	canvas.draw_arc(center, edge, angle - sweep, angle + sweep, 20, Color(tint.darkened(0.55), opacity * 0.72), 5.5, true)
	canvas.draw_arc(center, edge, angle - sweep, angle + sweep, 20, Color(tint, opacity * 0.85), 2.0, true)

func _chain(source: Vector2, axis: Vector2, length: float, time: float, tint: Color) -> void:
	var reach := length * (0.42 + 0.58 * sin(PI * time))
	var spacing := reach / 7.0
	var alpha := 1.0 - smoothstep(0.40, 0.98, time)
	for i in 7:
		var center := source + axis * ((i + .5) * spacing)
		center += axis.orthogonal() * sin(i * 0.53 + time * TAU) * length * 0.07
		var tilt := 0.43 if i % 2 == 0 else 0.72
		canvas.draw_set_transform(center, axis.angle(), Vector2(1.0, tilt))
		canvas.draw_arc(Vector2.ZERO, spacing * 0.62, 0.0, TAU, 14, Color("262322", alpha), 3.4, true)
		canvas.draw_arc(Vector2.ZERO, spacing * 0.58, -2.7, 0.45, 10, Color(tint, alpha), 1.5, true)
	canvas.draw_set_transform(Vector2.ZERO)

func _fangs(center: Vector2, axis: Vector2, height: float, time: float, tint: Color) -> void:
	var alpha := 1.0 - smoothstep(0.41, 1.0, time)
	var jaw := height * lerpf(0.36, 0.04, smoothstep(0.0, 0.61, time))
	var normal := axis.orthogonal()
	for side: float in [-1.0, 1.0]:
		var base := center + normal * jaw * side - axis * height * 0.11
		var edge := base + axis * height * 0.43
		var tooth := base.lerp(edge, 0.67) - normal * height * 0.15 * side
		canvas.draw_colored_polygon(PackedVector2Array([base, edge, tooth]), Color(tint, alpha * 0.91))
		canvas.draw_line(base, edge, Color("3a322c", alpha), 1.7, true)

func _mist(center: Vector2, axis: Vector2, height: float, time: float, tint: Color) -> void:
	var alpha := sin(PI * time) * 0.55
	var forward := axis * height * lerpf(-0.55, 0.51, time)
	for i in 7:
		var stagger := float(i) / 7.0
		var point := center + forward - axis * height * 0.41 * stagger
		point += axis.orthogonal() * sin(i * 2.37) * height * 0.08
		var radius := height * (0.08 + stagger * 0.08 + time * 0.12)
		canvas.draw_set_transform(point, axis.angle(), Vector2(1.0, 0.56))
		canvas.draw_circle(Vector2.ZERO, radius, Color(tint.darkened(stagger * 0.29), alpha * (0.73 - stagger * 0.50)),
			true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)

func _chips(center: Vector2, axis: Vector2, height: float, time: float, tint: Color) -> void:
	var alpha := sin(PI * time)
	for i in 7:
		var angle := float(i) * TAU / 7.0 + axis.angle()
		var point := center + Vector2.from_angle(angle) * height * lerpf(0.12, 0.43, time)
		var span := height * (0.05 + float(i % 3) * 0.018)
		var edge := Vector2.from_angle(angle + time * 0.62) * span
		canvas.draw_colored_polygon(PackedVector2Array([point, point + edge, point + edge.orthogonal() * .65]),
			Color(tint, alpha))
