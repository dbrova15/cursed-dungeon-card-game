extends PanelContainer

signal action(key: String, value: Variant, version: int)

const Phase := DungeonRun.Phase

@onready var title: Label = $Insets/Row/Title
@onready var description: Label = $Insets/Row/Description
@onready var choices: HBoxContainer = $Insets/Row/Choices
var version := 0

func render(run: DungeonRun) -> void:
	version = run.revision
	visible = run.phase == Phase.ESCAPE
	if visible:
		BattleText.message(title, "phase.escape")
		BattleText.message(description, "hud.escape_cost", {"count": run.escape_price()})
		BattleText.message($Insets/Row/Choices/Stay, "action.stay")
		BattleText.message($Insets/Row/Choices/Flee, "action.confirm_escape")

func choose(key: String) -> void:
	if is_visible_in_tree():
		action.emit(key, null, version)
