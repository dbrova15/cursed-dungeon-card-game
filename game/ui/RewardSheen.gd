extends ColorRect

@export_range(0.24, 0.85, 0.01, "suffix:s") var sweep_seconds := 0.43

func _ready() -> void:
	var surface := material as ShaderMaterial
	var sweep := create_tween()
	sweep.tween_method(_sweep.bind(surface), 0.0, 1.0, sweep_seconds)
	sweep.tween_callback(queue_free)

func _sweep(progress: float, surface: ShaderMaterial) -> void:
	surface.set_shader_parameter("progress", progress)
