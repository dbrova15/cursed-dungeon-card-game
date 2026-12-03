extends Control

signal action(key: String, value: Variant, version: int)

@onready var escape_button: Button = $Buttons/Escape
@onready var end_turn_button: Button = $Buttons/EndTurn
@onready var hint: PanelContainer = $Hint
@onready var hint_title: Label = $Hint/Lines/Title
@onready var hint_detail: Label = $Hint/Lines/Detail

var revision := 0

func render(run: DungeonRun) -> void:
	BattleText.message(escape_button, "action.escape", {}, &"accessibility_name")
	BattleText.message(escape_button, "action.escape_hint", {}, &"accessibility_description")
	BattleText.message(end_turn_button, "action.end_turn", {}, &"accessibility_name")
	BattleText.message(end_turn_button, "action.end_turn_hint", {}, &"accessibility_description")
	revision = run.revision
	visible = run.phase == DungeonRun.Phase.PLAY
	escape_button.visible = visible and run.can_escape()
	if not visible:
		hide_hint()

func show_hint(path: NodePath) -> void:
	var button: Button = get_node(path)
	BattleText.bind(hint_title, &"text", BattleText.source_for(button, &"accessibility_name"))
	BattleText.bind(hint_detail, &"text", BattleText.source_for(button, &"accessibility_description"))
	hint.show()

func hide_hint() -> void:
	hint.hide()

func choose(key: String) -> void:
	hide_hint()
	action.emit(key, null, revision)
