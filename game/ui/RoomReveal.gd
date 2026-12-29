extends Control

signal landed(token: int)

@onready var board := $Stage/World/Board
@onready var result_marker: Marker2D = $Stage/World/ResultAnchor/DiceResult
@onready var pause_slot: Control = %RevealPauseSlot
@onready var result_hold: Timer = $ResultHold

var _pending_token := -1
func _ready() -> void:
	board.set_result_slot(result_marker)

func roll(face: int, token: int, revisiting: bool) -> void:
	result_hold.stop()
	_pending_token = -1
	%Title.text = "maze.revisit_checking" if revisiting else "maze.phase.reveal"
	board.roll(face, token)

func cancel() -> void:
	result_hold.stop()
	_pending_token = -1
	board.cancel_roll()

func _on_board_landed(token: int) -> void:
	_pending_token = token
	result_hold.start()

func _on_result_hold_timeout() -> void:
	var token := _pending_token
	_pending_token = -1
	if token >= 0:
		landed.emit(token)
