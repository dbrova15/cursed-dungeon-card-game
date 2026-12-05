extends Node2D

@export_range(4.0, 10.0, 0.05, "suffix:Hz") var flap_rate: float = 6.0

@onready var _left: Polygon2D = $Wings/Left
@onready var _right: Polygon2D = $Wings/Right
@onready var _body: Polygon2D = $Body

func sample(time: float, bank: float) -> void:
	var phase := TAU * time * flap_rate
	# Між серіями змахів кажан коротко тримає крила розгорнутими.
	var glide := smoothstep(0.65, 1.0, 0.5 + 0.5 * sin(time * 3.8))
	var effort := lerpf(1.0, 0.24, glide)
	var right_stroke := _stroke(phase - 0.28 * bank) * effort
	var left_stroke := _stroke(phase + 0.28 * bank + 0.18) * effort
	_pose_wing(_right, right_stroke, bank, 1.0)
	_pose_wing(_left, left_stroke, -bank, -1.0)
	_body.scale.x = 1.0 - absf(bank) * 0.18

func _stroke(phase: float) -> float:
	# Нерівномірна фаза робить змах і підйом крила різними за швидкістю.
	return sin(phase + 0.32 * sin(phase))

func _pose_wing(wing: Polygon2D, stroke: float, perspective: float, side: float) -> void:
	var fold := absf(stroke)
	wing.rotation = side * (0.72 * stroke + 0.19 * perspective)
	wing.scale = Vector2(
		(1.0 - 0.25 * fold) * (1.0 - 0.30 * maxf(perspective, 0.0)),
		1.0 - 0.19 * fold
	)
