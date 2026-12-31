@tool
extends Control

const SIZE := 32.0
const CENTER := Vector2(16, 11.75)
const POINTER := [Vector2(7.5, 20), Vector2(24.5, 20), Vector2(16, 31.5)]
const POINTER_INSET := [Vector2(11, 21.5), Vector2(21, 21.5), Vector2(16, 29.25)]
const HELMET := [
	Vector2(9.2, 10.5), Vector2(10.6, 6.5), Vector2(13.3, 4.75), Vector2(18.7, 4.75),
	Vector2(21.4, 6.5), Vector2(22.8, 10.5), Vector2(21.6, 15.75), Vector2(18, 19.1),
	Vector2(14, 19.1), Vector2(10.4, 15.75),
]
const VISOR := [
	Vector2(10.8, 10.5), Vector2(16, 11.8), Vector2(21.2, 10.5), Vector2(20.4, 12.9),
	Vector2(16.9, 13.3), Vector2(16, 16.4), Vector2(15.1, 13.3), Vector2(11.6, 12.9),
]

@export var metal_color := Color("#e9ce8c")
@export var helmet_color := Color("#fff0c3")
@export var enamel_color := Color("#24251e")
@export var edge_color := Color("#14140e")

func _draw() -> void:
	var extent := minf(size.x, size.y)
	var origin := (size - Vector2.ONE * extent) * 0.5
	draw_set_transform(origin, 0, Vector2.ONE * (extent / SIZE))
	draw_colored_polygon(PackedVector2Array(POINTER), edge_color)
	draw_colored_polygon(PackedVector2Array(POINTER_INSET), metal_color)
	draw_circle(CENTER, 11.5, edge_color, true, -1.0, true)
	draw_circle(CENTER, 10.25, metal_color, true, -1.0, true)
	draw_circle(CENTER, 8.85, enamel_color, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array(HELMET), helmet_color)
	draw_colored_polygon(PackedVector2Array(VISOR), enamel_color)
