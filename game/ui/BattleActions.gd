extends Control

signal action(key: String, value: Variant, version: int)

@onready var escape_button: Button = $Buttons/Escape
@onready var end_turn_button: Button = $Buttons/EndTurn
@onready var hint: PanelContainer = $Hint
@onready var hint_title: Label = $Hint/Lines/Title
@onready var hint_detail: Label = $Hint/Lines/Detail

var revision := 0

func render(run: DungeonRun) -> void:
	revision = run.revision
	visible = run.phase == DungeonRun.Phase.PLAY
	escape_button.visible = visible and run.can_escape()
	if not visible:
		hide_hint()

func show_hint(path: NodePath) -> void:
	var button: Button = get_node(path)
	hint_title.text = button.accessibility_name
	hint_detail.text = button.accessibility_description
	hint.show()

func hide_hint() -> void:
	hint.hide()

func choose(key: String) -> void:
	hide_hint()
	action.emit(key, null, revision)
