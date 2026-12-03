extends Node2D

const FLAME_IMAGE_HEIGHT := 85.0

@export_range(3.0, 10.0, 0.1, "suffix:px") var flame_height: float = 6.5
@export_range(0.0, 1.0, 0.01) var intensity: float = 0.82
@export_range(0.0, 6.283, 0.01, "radians_as_degrees") var phase: float = 0.0

@onready var _flame: Sprite2D = $Flame
@onready var _glow: ShaderMaterial = $Glow.material as ShaderMaterial

func sample(time: float, movement: float, flicker: float) -> void:
	var scale_px := flame_height / FLAME_IMAGE_HEIGHT
	var wobble := sin(4.61 * time + phase) * 0.62 + sin(7.12 * time + 1.7 * phase) * 0.38
	var sway := sin(2.95 * time + phase)
	# Offset текстури в сцені ставить її основу на локальний початок координат ґнота.
	_flame.scale = Vector2(1.0 + sway * 0.05 * movement, 1.0 + wobble * 0.10 * movement) * scale_px
	_flame.rotation = sway * 0.073 * movement
	_flame.modulate.a = intensity * (0.91 + wobble * 0.09 * flicker)
	_glow.set_shader_parameter(&"strength", (0.025 + 0.009 * wobble * flicker) * intensity)
