@tool
extends Node3D

@export_range(0.0, 10.0, 0.05) var phase := 0.0:
	set(value):
		phase = value
		if is_node_ready():
			$Flame.set_instance_shader_parameter(&"phase", phase)
@export_range(0.0, 0.5, 0.01) var flicker_depth := 0.23

@onready var light: OmniLight3D = $Firelight
@onready var flame: MeshInstance3D = $Flame
@onready var resting_energy := light.light_energy
@onready var _resting_flame_height: float = flame.scale.y
var elapsed := 0.0
var _impact := 0.0
var _impact_time := 0.0

func react_to_impact(strength: float) -> void:
	_impact = strength
	_impact_time = 0.0

func _ready() -> void:
	flame.set_instance_shader_parameter(&"phase", phase)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	elapsed += delta
	var sample := elapsed + phase
	var flicker := 0.50 * sin(sample * 7.0) + 0.31 * sin(sample * 11.3) + 0.19 * sin(sample * 17.5)
	_impact_time += delta
	var lift := _impact * (1.0 - smoothstep(0.02, 0.32, _impact_time))
	light.light_energy = resting_energy * (1.0 + flicker_depth * flicker + lift)
	if lift > 0.0 or not is_equal_approx(flame.scale.y, _resting_flame_height):
		flame.scale.y = _resting_flame_height * (1.0 + lift * 0.52)
