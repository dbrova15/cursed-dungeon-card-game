extends Resource

enum Category { WEAK, MEDIUM, HARD }

@export var material_pair := &"bone_on_stone"
@export var weak: Array[AudioStream] = []
@export var medium: Array[AudioStream] = []
@export var hard: Array[AudioStream] = []

@export_group("Контакти")
@export_range(0.01, 4.0, 0.01) var min_impulse := 0.15
@export_range(0.02, 8.0, 0.01) var hard_impulse := 1.18
@export_range(0.05, 4.0, 0.01) var min_closing_speed := 0.55
@export_range(0.1, 12.0, 0.01) var hard_closing_speed := 4.7
@export_range(0.10, 0.80, 0.01) var rearm_ratio := 0.48
@export_range(1.1, 4.0, 0.05) var reimpact_ratio := 1.8
@export_range(0.02, 0.08, 0.001, "suffix:s") var cooldown_seconds := 0.034

@export_group("Мікс")
@export_range(0.05, 0.7, 0.01) var medium_strength := 0.30
@export_range(0.4, 0.95, 0.01) var hard_strength := 0.70
@export_range(-50.0, 0.0, 0.1, "suffix:dB") var quiet_db := -27.0
@export_range(-35.0, 0.0, 0.1, "suffix:dB") var loud_db := -12.0
@export_range(0.0, 0.1, 0.005) var pitch_variation := 0.04
@export_range(0.0, 2.0, 0.1, "suffix:dB") var gain_variation_db := 0.7

func category(strength: float) -> Category:
	if strength >= maxf(hard_strength, medium_strength):
		return Category.HARD
	if strength >= medium_strength:
		return Category.MEDIUM
	return Category.WEAK

func samples(category_id: Category) -> Array[AudioStream]:
	match category_id:
		Category.HARD: return hard
		Category.MEDIUM: return medium
		_: return weak
