extends Node

@export_range(1, 6, 1) var preview_face := 4

@onready var reveal := $Interface/RoomReveal
@onready var board = reveal.board
@onready var result_marker: Marker2D = reveal.result_marker

var _roll_token := 0

func _ready() -> void:
	board.sound_enabled = true
	roll_preview.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		get_viewport().set_input_as_handled()
		roll_preview()

func roll_preview() -> void:
	if board.active_token >= 0:
		return
	_roll_token += 1
	reveal.roll(preview_face, _roll_token, false)
