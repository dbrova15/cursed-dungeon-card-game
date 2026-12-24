extends Button

func show_choice(title: Callable, detail: Callable, reason: Dictionary) -> void:
	var action_name: Label = %ActionName
	var outcome: Label = %Outcome
	var summary := func() -> String: return detail.call().replace("\n", " · ")
	if not reason.is_empty():
		summary = BattleText.join.bind(summary, RunText.reason.bind(reason))
		action_name.modulate = Color(0.75, 0.75, 0.75)
	BattleText.bind(action_name, &"text", title)
	BattleText.bind(outcome, &"text", summary)
	BattleText.bind(self, &"accessibility_name", title)
	BattleText.bind(self, &"accessibility_description", summary)
