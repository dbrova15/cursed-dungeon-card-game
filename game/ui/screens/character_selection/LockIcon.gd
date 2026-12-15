@tool
extends Control

const LOCK_COLOR := Color(0.80, 0.62, 0.41)
const KEYHOLE_COLOR := Color(0.18, 0.115, 0.075)

@export_range(0.5, 2.0, 0.05) var icon_scale := 1.0:
	set(value):
		icon_scale = value
		queue_redraw()

func _draw() -> void:
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * icon_scale)
	draw_arc(Vector2(0, -1), 3.15, PI, TAU, 16, LOCK_COLOR, 1.6, true)
	draw_rect(Rect2(Vector2(-4.2, -1), Vector2(8.4, 6.2)), LOCK_COLOR)
	draw_circle(Vector2(0, 1.5), 0.9, KEYHOLE_COLOR, true, -1.0, true)
	draw_line(Vector2(0, 1.5), Vector2(0, 3.25), KEYHOLE_COLOR, 1.15, true)
