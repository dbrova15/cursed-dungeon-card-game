extends Control

@export var increase := false
@export var stroke := Color("#e9d8ac")
@export_range(1.0, 4.0, 0.25) var stroke_width := 1.75

func _draw() -> void:
	var extent := minf(size.x, size.y)
	var lens := size * 0.44
	var radius := extent * 0.27
	var diagonal := Vector2.ONE.normalized()
	draw_arc(lens, radius, 0.0, TAU, 24, stroke, stroke_width, true)
	draw_line(lens + diagonal * radius, lens + diagonal * extent * 0.53, stroke, stroke_width + 0.5, true)
	var arm := radius * 0.46
	draw_line(lens - Vector2(arm, 0), lens + Vector2(arm, 0), stroke, stroke_width, true)
	if increase:
		draw_line(lens - Vector2(0, arm), lens + Vector2(0, arm), stroke, stroke_width, true)
