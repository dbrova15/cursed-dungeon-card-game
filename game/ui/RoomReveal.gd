extends Control

signal landed(token: int)
signal result_confirmed(token: int)

const PopupTextFit := preload("res://game/ui/PopupTextFit.gd")

@onready var board := $Stage/World/Board
@onready var result_marker: Marker2D = $Stage/World/ResultAnchor/DiceResult
@onready var revisit_result_marker: Marker2D = $Stage/World/RevisitResultAnchor/DiceResult
@onready var pause_slot: Control = %RevealPauseSlot
@onready var result_hold: Timer = $ResultHold

@onready var result_panel: PanelContainer = %ResultPanel
@onready var result_continue: Button = %Continue
@onready var result_layout: VBoxContainer = $ResultLayout
@onready var _room_panel_offset := result_layout.offset_top

var _pending_token := -1
var _confirmation_token := -1

func _ready() -> void:
	board.set_result_slot(result_marker)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and result_panel.visible:
		BattleText.refresh_tree(result_panel)
		fit_result_text()

func roll(face: int, token: int, revisiting: bool, tutorial := false) -> void:
	result_hold.stop()
	dismiss_result()
	_pending_token = -1
	%Title.text = "maze.revisit_checking" if revisiting else "maze.phase.reveal"
	board.set_result_slot(revisit_result_marker if revisiting and tutorial else result_marker)
	board.roll(face, token)

func cancel() -> void:
	result_hold.stop()
	dismiss_result()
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

func present_result(face: int, token: int, revisiting: bool, message: String) -> void:
	if _confirmation_token == token:
		return
	_confirmation_token = token
	var anchor: float = $RevisitPanelBounds.anchor_top if revisiting else 0.0
	result_layout.anchor_top = 0.0
	result_layout.anchor_bottom = anchor
	result_layout.anchor_top = anchor
	var top: float = $RevisitPanelBounds.offset_top if revisiting else _room_panel_offset
	result_layout.offset_top = top
	result_layout.offset_bottom = top
	BattleText.message(%ResultText, message, {"face": face})
	%OutcomeLegend.visible = not revisiting and message == "tutorial.die_enemy"
	if %OutcomeLegend.visible:
		BattleText.message(%OutcomeLegend, "tutorial.die_outcomes")
	BattleText.message(result_continue, "tutorial.next")
	%Faces.present(face, revisiting)
	fit_result_text()
	result_panel.show()

func fit_result_text() -> void:
	PopupTextFit.fit(%ResultText, %ResultText.custom_maximum_size.x)
	if %OutcomeLegend.visible:
		PopupTextFit.fit(%OutcomeLegend, %OutcomeLegend.custom_maximum_size.x)

func dismiss_result() -> void:
	result_panel.hide()
	_confirmation_token = -1

func _on_continue_pressed() -> void:
	if result_panel.is_visible_in_tree() and not get_tree().paused:
		result_confirmed.emit(_confirmation_token)
