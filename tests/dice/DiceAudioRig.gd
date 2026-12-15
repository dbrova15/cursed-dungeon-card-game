extends RefCounted

const BoardView := preload("res://game/board/Board.gd")

enum Scenario { NORMAL, LOW, HIGH, CORNER, ROLLING, STILL }

var _board: BoardView
var _start: Vector3
var _velocity: Vector3
var _spin: Vector3
var _tilt: float

func _init(board: BoardView) -> void:
	_board = board
	_start = board.start.position
	_velocity = board.launch_velocity
	_spin = board.launch_spin
	_tilt = board.launch_tilt

func configure(scenario: Scenario) -> void:
	var board := _board
	board.start.position = _start
	board.launch_velocity = _velocity
	board.launch_spin = _spin
	board.launch_tilt = _tilt
	if scenario == Scenario.NORMAL:
		return
	board.start.position = Vector3(-3.0, 0.85, -3.8)
	board.launch_velocity = Vector3.ZERO
	board.launch_spin = Vector3.ZERO
	board.launch_tilt = 18.0
	match scenario:
		Scenario.HIGH:
			board.start.position.y = 3.6
		Scenario.CORNER:
			board.start.position.y = 1.45
			board.launch_tilt = 37.0
		Scenario.ROLLING:
			board.start.position.y = 0.66
			board.launch_velocity = Vector3(1.7, 0, 0)
			board.launch_spin = Vector3(0, 0, -2.8)
			board.launch_tilt = 13.0
		Scenario.STILL:
			board.start.position.y = 0.516
			board.launch_tilt = 0.0
