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
		option("Залишитися", "", "cancel", null)
		option("Підтвердити втечу", "Скверна +%d. Нагороду втрачено." % run.escape_price(), "flee", null)

func option(title: String, detail: String, key: String, value: Variant) -> Button:
	var button := Button.new()
	button.text = title if detail.is_empty() else "%s\n%s" % [title, detail]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action.emit.bind(key, value, version))
	choices.add_child(button)
	return button
