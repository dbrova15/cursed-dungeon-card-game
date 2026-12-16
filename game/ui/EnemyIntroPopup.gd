extends Control

signal completed

@export var appearance_sounds: Dictionary[String, AudioStream]

@onready var timer: Timer = $DisplayTimer
@onready var sound: AudioStreamPlayer = $AppearanceSound
@onready var continue_button: Button = %ContinueButton

var enemy_id := ""

func present(id: String, portrait: Texture2D) -> void:
	enemy_id = id
	%Portrait.texture = portrait
	localize()
	show()
	reset_focus.call_deferred()
	sound.stream = appearance_sounds.get(id)
	if sound.stream != null:
		sound.play()
	timer.start()

func reset_focus() -> void:
	if is_visible_in_tree() and not get_tree().paused:
		continue_button.grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		localize()

func localize() -> void:
	%EnemyName.text = ContentText.title("enemy", enemy_id)
	%Introduction.text = ContentText.field("enemy", enemy_id, "intro")
	continue_button.text = Localization.text("enemy_intro.continue")

func _on_display_timeout() -> void:
	if not sound.playing:
		_on_continue_pressed()

func _on_appearance_finished() -> void:
	if timer.is_stopped():
		_on_continue_pressed()

func _on_continue_pressed() -> void:
	if not visible or get_tree().paused:
		return
	timer.stop()
	sound.stop()
	hide()
	completed.emit()
