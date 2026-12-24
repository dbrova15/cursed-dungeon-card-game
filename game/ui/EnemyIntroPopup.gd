extends Control

signal completed

@export var appearance_sounds: Dictionary[String, AudioStream]
@export var appearance_volume_offsets: Dictionary[String, float]

@onready var timer: Timer = $DisplayTimer
@onready var sound: AudioStreamPlayer = $AppearanceSound
@onready var continue_button: Button = %ContinueButton
@onready var appearance_volume_db := sound.volume_db

var enemy_id := ""
var auto_dismiss := true
var show_tutorial_hint := false
var priest_transition := false

func present(id: String, portrait: Texture2D, advance_automatically := true, tutorial := false) -> void:
	enemy_id = id
	auto_dismiss = advance_automatically
	show_tutorial_hint = tutorial
	priest_transition = false
	show_popup(portrait)
	sound.stream = appearance_sounds.get(id)
	if sound.stream != null:
		sound.volume_db = appearance_volume_db + appearance_volume_offsets.get(id, 0.0)
		sound.play()
	if auto_dismiss:
		timer.start()
	else:
		timer.stop()

func present_priest_transition(portrait: Texture2D) -> void:
	priest_transition = true
	auto_dismiss = false
	show_tutorial_hint = false
	timer.stop()
	sound.stop()
	show_popup(portrait)

func show_popup(portrait: Texture2D) -> void:
	%Portrait.texture = portrait
	localize()
	show()
	reset_focus.call_deferred()

func reset_focus() -> void:
	if is_visible_in_tree() and not get_tree().paused:
		continue_button.grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		localize()

func localize() -> void:
	%TutorialHint.visible = show_tutorial_hint
	if priest_transition:
		%EnemyName.text = Localization.text("enemy_intro.priest_phase_two")
		%Introduction.text = Localization.text("enemy_intro.priest_rebirth")
		continue_button.text = Localization.text("enemy_intro.resume_battle")
		return
	%EnemyName.text = ContentText.title("enemy", enemy_id)
	%Introduction.text = ContentText.field("enemy", enemy_id, "intro")
	if show_tutorial_hint:
		%TutorialHint.text = Localization.text("tutorial.enemy_intro")
	continue_button.text = Localization.text("enemy_intro.continue")

func _on_display_timeout() -> void:
	if auto_dismiss and not sound.playing:
		_on_continue_pressed()

func _on_appearance_finished() -> void:
	if auto_dismiss and timer.is_stopped():
		_on_continue_pressed()

func _on_continue_pressed() -> void:
	if not visible or get_tree().paused:
		return
	timer.stop()
	sound.stop()
	hide()
	completed.emit()
