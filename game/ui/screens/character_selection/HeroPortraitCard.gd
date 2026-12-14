extends Button
class_name HeroPortraitCard

@export var locked_portrait_tint := Color(0.68, 0.65, 0.62, 1.0)

@onready var portrait: TextureRect = %Portrait
@onready var title: Label = %NameLabel
@onready var status: Label = %StatusLabel

func update_card(hero_name: String, availability: String, playable: bool) -> void:
	title.text = hero_name
	status.text = availability
	portrait.self_modulate = Color.WHITE if playable else locked_portrait_tint
	accessibility_name = Localization.text("selection.card_accessibility", {
		"name": hero_name, "status": availability,
	})
