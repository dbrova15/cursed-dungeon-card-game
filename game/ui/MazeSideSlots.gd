extends Node2D

@export var discard_parts: Array[Control]
@export var draw_parts: Array[Control]

@onready var die_result: Marker2D = $DieResult

func apply() -> void:
	move_stack(discard_parts, $Discard)
	move_stack(draw_parts, $Draw)

func move_stack(parts: Array[Control], destination: Marker2D) -> void:
	var offset := destination.global_position - parts[0].global_position
	for part in parts:
		part.global_position += offset
