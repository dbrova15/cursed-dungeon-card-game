extends Control

signal continue_requested

@export_range(0.0, 3.0, 0.05, "suffix:s") var fade_in_seconds := 1.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var fade_out_seconds := 0.5

@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var continue_button: Button = %ContinueButton

var fade: Tween
var submitted := false

func _ready() -> void:
	localize()
	continue_button.grab_focus()
	fade_to(0.0, fade_in_seconds)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	%Title.text = Localization.text("intro.catacombs.title")
	%Subtitle.text = Localization.text("intro.catacombs.subtitle")
	%Body.text = Localization.text("intro.catacombs.body")
	continue_button.text = Localization.text("intro.catacombs.continue")

func _on_continue_pressed() -> void:
	if submitted:
		return
	submitted = true
	continue_button.disabled = true
	await fade_to(1.0, fade_out_seconds).finished
	continue_requested.emit()

func fade_to(alpha: float, duration: float) -> Tween:
	if fade != null and fade.is_valid():
		fade.kill()
	fade = create_tween()
	fade.tween_property(fade_overlay, "color:a", alpha, duration)
	return fade
