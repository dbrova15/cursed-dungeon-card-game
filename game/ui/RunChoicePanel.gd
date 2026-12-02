extends PanelContainer

signal action(key: String, value: Variant, version: int)

const Phase := DungeonRun.Phase

@onready var choices: VBoxContainer = $Insets/Row/Choices
@onready var rewards := $Insets/Row/RewardCards
var version := 0

func render(run: DungeonRun, modal_open: bool) -> void:
	version = run.revision
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	rewards.clear_cards()
	var escaping := run.phase == Phase.ESCAPE
	var offering_rewards := run.phase == Phase.REWARD and not modal_open
	visible = escaping or offering_rewards
	choices.visible = escaping
	rewards.visible = offering_rewards
	if escaping:
		option("Залишитися", "", "cancel", null)
		option("Підтвердити втечу", "Скверна +%d. Нагороду втрачено." % run.escape_price(), "flee", null)
	elif offering_rewards:
		rewards.render(run)

func option(title: String, detail: String, key: String, value: Variant) -> Button:
	var button := Button.new()
	button.text = title if detail.is_empty() else "%s\n%s" % [title, detail]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action.emit.bind(key, value, version))
	choices.add_child(button)
	return button

func forward_reward(key: String, value: Variant, revision: int) -> void:
	action.emit(key, value, revision)
