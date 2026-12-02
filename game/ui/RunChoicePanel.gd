extends PanelContainer

signal action(key: String, value: Variant, version: int)

const Card := preload("res://game/ui/CardView.tscn")
const Phase := DungeonRun.Phase

@onready var art: TextureRect = $Insets/Row/EventArt
@onready var choices: VBoxContainer = $Insets/Row/Choices
@onready var rewards: HBoxContainer = $Insets/Row/RewardCards
@onready var target_panel: VBoxContainer = $Insets/Row/TargetPanel
@onready var target_list: VBoxContainer = $Insets/Row/TargetPanel/Scroll/Targets
@onready var target_scroll: ScrollContainer = $Insets/Row/TargetPanel/Scroll
@onready var target_hint: Label = $Insets/Row/TargetPanel/Hint
@onready var confirm: Button = $Insets/Row/TargetPanel/Footer/Confirm
@onready var back: Button = $Insets/Row/TargetPanel/Footer/Back
var selected: Array[int] = []
var version := 0
var target_limit := 0

func render(run: DungeonRun) -> void:
	version = run.revision
	for container in [choices, rewards, target_list]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	selected.clear()
	visible = run.phase in [Phase.EVENT, Phase.TARGET, Phase.REWARD, Phase.ESCAPE]
	choices.visible = run.phase in [Phase.EVENT, Phase.ESCAPE]
	art.visible = run.phase == Phase.EVENT
	rewards.visible = run.phase == Phase.REWARD
	target_panel.visible = run.phase == Phase.TARGET
	match run.phase:
		Phase.ESCAPE:
			option("Залишитися", "", "cancel", null)
			option("Підтвердити втечу", "Скверна +%d. Нагороду втрачено." % run.escape_price(), "flee", null)
		Phase.EVENT:
			render_event(run)
		Phase.REWARD:
			render_rewards(run)
		Phase.TARGET:
			render_targets(run)

func option(title: String, detail: String, key: String, value: Variant) -> Button:
	var button := Button.new()
	button.text = title if detail.is_empty() else "%s\n%s" % [title, detail]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(action.emit.bind(key, value, version))
	choices.add_child(button)
	return button

func render_event(run: DungeonRun) -> void:
	var event := Registry.get_event(run.current_room().id)
	art.texture = CatacombArt.texture(event.get("art_id", event.id))
	for id in run.event_choice_ids():
		var choice: Dictionary = event.choices[id]
		var detail := RunChoices.describe(choice.effects, run.hero, run.profile, run.difficulty)
		var reason := RunChoices.unavailable(choice.effects, run.hero, run.cards, run.profile)
		if not reason.is_empty():
			detail += "\n" + reason
		var button := option(choice.name, detail, "event", id)
		button.disabled = not reason.is_empty()

func render_rewards(run: DungeonRun) -> void:
	for id in run.reward_ids:
		var reward := Registry.get_reward(id)
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rewards.add_child(column)
		var card := Card.instantiate() as Button
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(card)
		var detail := RunChoices.describe(reward.effects, run.hero, run.profile, run.difficulty)
		if reward.type == "active":
			var model := Registry.get_card(reward.effects.card)
			detail = model.description
			card.show_card(model.id, reward.name, detail, int(model.cost))
		else:
			var art_id: String = "rest" if reward.effects.has("heal") else id
			var metrics: Dictionary = reward.effects.duplicate()
			if metrics.has("heal"):
				metrics.heal = mini(int(metrics.heal), run.hero.hp_max - run.hero.hp)
			if metrics.has("hp_cost"):
				metrics.hp = -int(metrics.hp_cost)
			card.show_card(art_id, reward.name, detail, -1, metrics)
		card.pressed.connect(action.emit.bind("reward", id, version))
		var summary := Label.new()
		summary.text = detail
		summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(summary)

func render_targets(run: DungeonRun) -> void:
	var indices := RunChoices.candidates(run.cards, run.selection_effects)
	target_limit = mini(int(run.selection_effects.remove_max), mini(indices.size(), run.cards.size() - 1))
	target_hint.text = "%s · %s" % [run.selection_name, RunChoices.describe(run.selection_effects, run.hero, run.profile, run.difficulty)]
	confirm.disabled = true
	back.visible = not run.selection_forced
	target_scroll.set_deferred("scroll_vertical", 0)
	for index in indices:
		var card := Registry.get_card(run.cards[index])
		var button := CheckButton.new()
		button.text = "%d · %s" % [index + 1, card.name]
		button.tooltip_text = card.get("tooltip", card.description)
		button.toggled.connect(select_target.bind(index, button))
		target_list.add_child(button)

func select_target(on: bool, index: int, button: CheckButton) -> void:
	if not on:
		selected.erase(index)
	elif selected.size() < target_limit:
		selected.append(index)
	else:
		button.set_pressed_no_signal(false)
	confirm.disabled = selected.is_empty()

func confirm_targets() -> void:
	action.emit("target", selected.duplicate(), version)

func go_back() -> void:
	action.emit("back", null, version)
