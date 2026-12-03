extends PanelContainer

signal action(key: String, value: Variant, version: int)

const Phase := DungeonRun.Phase

@onready var choices: VBoxContainer = $Insets/Row/Choices
var version := 0

func render(run: DungeonRun) -> void:
	version = run.revision
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	visible = run.phase == Phase.ESCAPE
	if visible:
		option("action.stay", "cancel")
		option("action.confirm_escape", "flee", Localization.text.bind("action.escape_detail", {"count": run.escape_price()}))

func option(title_key: String, key: String, detail := Callable()) -> void:
	var button := Button.new()
	var title := Localization.text.bind(title_key)
	BattleText.bind(button, &"text", BattleText.join.bind(title, detail) if detail.is_valid() else title)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action.emit.bind(key, null, version))
	choices.add_child(button)
