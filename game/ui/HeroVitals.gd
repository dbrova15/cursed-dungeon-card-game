class_name HeroVitals
extends Control

@onready var health_label: Label = $Vital
@onready var blight_label: Label = $Blight
@onready var vitality_material: ShaderMaterial = $Orb/OrbGlaze.material

func update_vitality(current_hp: int, maximum_hp: int) -> void:
	var level := clampf(float(current_hp) / maximum_hp, 0.0, 1.0) if maximum_hp > 0 else 1.0
	vitality_material.set_shader_parameter("fill_ratio", level)
	health_label.text = "HP\n%d/%d" % [current_hp, maximum_hp] if maximum_hp > 0 else "HP"

func update_blight(count: int) -> void:
	BattleText.message(blight_label, "hud.blight", {"count": count})
