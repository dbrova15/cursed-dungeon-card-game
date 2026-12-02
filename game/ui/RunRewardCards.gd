extends HBoxContainer

signal action(key: String, value: Variant, version: int)

const Card := preload("res://game/ui/CardView.tscn")

func clear_cards() -> void:
	for column in get_children():
		remove_child(column)
		column.queue_free()

func render(run: DungeonRun) -> Button:
	var first: Button
	for id in run.reward_ids:
		var card := add_reward(run, id)
		if first == null and not card.disabled:
			first = card
	return first

func add_reward(run: DungeonRun, id: String) -> Button:
	var reward := Registry.get_reward(id)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(column)
	var card := Card.instantiate() as Button
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(card)
	var detail := RunChoices.describe(reward.effects, run.hero, run.profile, run.difficulty)
	if reward.type == "active":
		var model := Registry.get_card(reward.effects.card)
		detail = model.description
		card.show_card(model.id, reward.name, detail, int(model.cost))
	else:
		var metrics: Dictionary = reward.effects.duplicate()
		if metrics.has("heal"):
			metrics.heal = mini(int(metrics.heal), run.hero.hp_max - run.hero.hp)
		if metrics.has("hp_cost"):
			metrics.hp = -int(metrics.hp_cost)
		card.show_card(id, reward.name, detail, -1, metrics)
	if run.reward_available(id):
		card.pressed.connect(action.emit.bind("reward", id, run.revision))
	else:
		card.disabled = true
		card.focus_mode = Control.FOCUS_NONE
	var summary := Label.new()
	summary.text = detail
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(summary)
	return card
