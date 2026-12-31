extends Control

signal completed

const PopupTextFit := preload("res://game/ui/PopupTextFit.gd")

@export var appearance_sounds: Dictionary[String, AudioStream]
@export var appearance_volume_offsets: Dictionary[String, float]
@export var room_result_minimum_size := Vector2(560.0, 196.0)
@export var room_result_illustration: Texture2D
@export_group("Tutorial Layout")
@export var tutorial_portrait_size := Vector2(208, 224)
@export_range(250, 480, 1, "suffix:px") var tutorial_text_width := 342.0

@onready var panel: PanelContainer = $Center/Panel
@onready var intro_minimum_size := panel.custom_minimum_size
@onready var timer: Timer = $DisplayTimer
@onready var sound: AudioStreamPlayer = $AppearanceSound
@onready var continue_button: Button = %ContinueButton
@onready var appearance_volume_db := sound.volume_db

var enemy_id := ""
var auto_dismiss := true
var show_tutorial_hint := false
var priest_transition := false
var enemy_arrived_on_revisit := false
var unchanged_room := false
var auto_focus := true
var compact_layout := false

func present(id: String, portrait: Texture2D, advance_automatically := true, tutorial := false,
		arrived_on_revisit := false, focus_initially := true) -> void:
	enemy_id = id
	auto_dismiss = advance_automatically
	auto_focus = focus_initially
	show_tutorial_hint = tutorial
	priest_transition = false
	unchanged_room = false
	enemy_arrived_on_revisit = arrived_on_revisit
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
	auto_focus = true
	priest_transition = true
	unchanged_room = false
	enemy_arrived_on_revisit = false
	auto_dismiss = false
	show_tutorial_hint = false
	timer.stop()
	sound.stop()
	show_popup(portrait)

func present_unchanged_room() -> void:
	auto_focus = true
	unchanged_room = true
	enemy_arrived_on_revisit = false
	auto_dismiss = false
	show_tutorial_hint = false
	priest_transition = false
	timer.stop()
	sound.stop()
	show_popup(room_result_illustration)

func show_popup(portrait: Texture2D) -> void:
	var text_only := unchanged_room and portrait == null
	panel.custom_minimum_size = room_result_minimum_size if text_only else intro_minimum_size
	%Portrait.texture = portrait
	%Portrait.visible = not text_only
	if compact_layout:
		panel.custom_minimum_size = Vector2.ZERO
		%Portrait.custom_minimum_size = tutorial_portrait_size
		$Center/Panel/Insets/Body/Details.alignment = BoxContainer.ALIGNMENT_CENTER
		%EnemyName.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		%Introduction.size_flags_vertical = Control.SIZE_FILL
		%TutorialHint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	localize()
	show()
	reset_focus.call_deferred()

func reset_focus() -> void:
	if auto_focus and is_visible_in_tree() and not get_tree().paused:
		continue_button.grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		localize()

func localize() -> void:
	%TutorialHint.visible = show_tutorial_hint
	if unchanged_room:
		%EnemyName.text = Localization.text("maze.revisit_unchanged_title")
		%Introduction.text = Localization.text("maze.revisit_unchanged_text")
		continue_button.text = Localization.text("maze.revisit_back_to_map")
		return
	if priest_transition:
		%EnemyName.text = Localization.text("enemy_intro.priest_phase_two")
		%Introduction.text = Localization.text("enemy_intro.priest_rebirth")
		continue_button.text = Localization.text("enemy_intro.resume_battle")
		return
	%EnemyName.text = ContentText.title("enemy", enemy_id)
	var introduction := ContentText.field("enemy", enemy_id, "intro")
	if enemy_arrived_on_revisit:
		introduction = Localization.text("maze.revisit_battle_text") + "\n\n" + introduction
	%Introduction.text = introduction
	if show_tutorial_hint:
		%TutorialHint.text = Localization.text("tutorial.enemy_intro")
	continue_button.text = Localization.text("enemy_intro.continue")
	if compact_layout:
		PopupTextFit.fit(%EnemyName, tutorial_text_width)
		PopupTextFit.fit(%Introduction, tutorial_text_width)
		if show_tutorial_hint:
			PopupTextFit.fit(%TutorialHint, tutorial_text_width)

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
