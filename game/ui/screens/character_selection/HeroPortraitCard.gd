extends Button
class_name HeroPortraitCard

@export var locked_portrait_tint := Color(0.62, 0.60, 0.58, 1.0)
@export var playable_idle_style: StyleBox
@export var locked_selected_style: StyleBox
@export var locked_focus_style: StyleBox

@onready var portrait: TextureRect = %Portrait
@onready var title: Label = %NameLabel
@onready var status: Label = %StatusLabel
@onready var lock_badge: Panel = %LockBadge
@onready var idle_style: StyleBox = get_theme_stylebox("normal")
@onready var selected_style: StyleBox = get_theme_stylebox("pressed")
@onready var hover_selected_style: StyleBox = get_theme_stylebox("hover_pressed")
@onready var focus_style: StyleBox = get_theme_stylebox("focus")

func update_card(hero_name: String, availability: String, playable: bool) -> void:
	title.text = hero_name
	status.text = availability
	portrait.self_modulate = Color.WHITE if playable else locked_portrait_tint
	lock_badge.visible = not playable
	add_theme_stylebox_override("normal", playable_idle_style if playable else idle_style)
	add_theme_stylebox_override("pressed", selected_style if playable else locked_selected_style)
	add_theme_stylebox_override("hover_pressed", hover_selected_style if playable else locked_selected_style)
	add_theme_stylebox_override("focus", focus_style if playable else locked_focus_style)
	accessibility_name = Localization.text("selection.card_accessibility", {
		"name": hero_name, "status": availability,
	})
