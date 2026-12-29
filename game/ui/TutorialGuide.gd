extends RefCounted

const LUNGE_CARD := "lunge"
const DISRUPTION_CARD := "lab_interrupting_strike"

static func hand_step(run: TutorialRun) -> PackedStringArray:
	var battle := run.battle
	if not run.is_guard_lesson():
		var key := "tutorial.wave_blight" if RunChoices.CORRUPTION in battle.deck.hand else "tutorial.wave"
		return PackedStringArray([key])
	if battle.round_number == 1:
		if not has_effect(battle.prepared, "block") and TutorialRun.GUARD_CARD in battle.deck.hand \
				and battle.player.can_pay_energy(Registry.get_card(TutorialRun.GUARD_CARD).cost):
			return PackedStringArray(["tutorial.guard", TutorialRun.GUARD_CARD])
		if not has_effect(battle.prepared, "damage"):
			var attack_card := playable_card(battle, "damage")
			if not attack_card.is_empty():
				return PackedStringArray(["tutorial.attack", attack_card])
		if battle.prepared.size() == 2 and battle.player.energy == 1:
			return PackedStringArray(["tutorial.resolve_third"])
		return PackedStringArray(["tutorial.resolve"])
	if battle.round_number == 2:
		return vow_step(battle)
	return counter_step(battle)

static func vow_step(battle: DungeonBattle) -> PackedStringArray:
	if "vow" not in battle.prepared and "vow" in battle.deck.hand \
			and battle.player.can_pay_energy(Registry.get_card("vow").cost):
		return PackedStringArray(["tutorial.vow", "vow"])
	var vow_index := battle.prepared.find("vow")
	var attack_index := first_attack_index(battle.prepared)
	if vow_index >= 0 and first_attack_index(battle.prepared, vow_index + 1) >= 0:
		return PackedStringArray(["tutorial.vow_bonus"])
	if attack_index >= 0 and vow_index > attack_index:
		return PackedStringArray(["tutorial.reorder"])
	if attack_index < 0:
		var attack_card := playable_card(battle, "damage")
		if not attack_card.is_empty():
			var key := "tutorial.vow_attack" if vow_index >= 0 else "tutorial.attack"
			return PackedStringArray([key, attack_card])
	return PackedStringArray(["tutorial.resolve"])

static func counter_step(battle: DungeonBattle) -> PackedStringArray:
	if DISRUPTION_CARD in battle.prepared:
		return PackedStringArray(["tutorial.disrupted"])
	if not has_effect(battle.prepared, "damage") and LUNGE_CARD in battle.deck.hand \
			and battle.player.can_pay_energy(Registry.get_card(LUNGE_CARD).cost):
		return PackedStringArray(["tutorial.prepared_block", LUNGE_CARD])
	if DISRUPTION_CARD in battle.deck.hand and battle.player.can_pay_energy(Registry.get_card(DISRUPTION_CARD).cost):
		return PackedStringArray(["tutorial.disrupt", DISRUPTION_CARD])
	return PackedStringArray(["tutorial.resolve"])

static func has_effect(ids: Array[String], effect: String) -> bool:
	return ids.any(func(id: String) -> bool: return Registry.get_card(id).effects.has(effect))

static func playable_card(battle: DungeonBattle, effect: String) -> String:
	for id: String in battle.deck.hand:
		var model := Registry.get_card(id)
		if model.effects.has(effect) and battle.player.can_pay_energy(model.cost):
			return id
	return ""

static func first_attack_index(ids: Array[String], start := 0) -> int:
	for index in range(start, ids.size()):
		if Registry.get_card(ids[index]).effects.has("damage"):
			return index
	return -1

static func summary_title(run: TutorialRun) -> StringName:
	if run.is_complete():
		return &"tutorial.complete"
	return &"tutorial.guard_complete" if run.is_guard_lesson() else &"tutorial.wave_complete"

static func summary_text(run: TutorialRun) -> Callable:
	if run.is_complete():
		return BattleText.join.bind(Localization.text.bind("tutorial.maze_complete"),
			Localization.text.bind("tutorial.menu_hint"), "\n\n")
	if run.is_guard_lesson():
		return Localization.text.bind("tutorial.guard_summary")
	return wave_summary.bind(run.battle.turn_history.back())

static func wave_summary(result: DungeonBattle.TurnResult) -> String:
	var blight := result.enemy_action_corruption_gained
	var outcome := Localization.text("tutorial.wave_blocked") if blight == 0 \
		else Localization.text("tutorial.wave_applied", {"count": blight})
	return RunText.journal_turn_summary(result) + "\n" + outcome

static func spotlight(hud, run: TutorialRun, hint: StringName, card: Control) -> void:
	var overlay: TutorialSpotlight = hud.tutorial_spotlight
	match run.phase:
		DungeonRun.Phase.EVENT:
			overlay.present(StringName(run.current_room().id), [], hud.decision_popup.get_node("Shade"))
		DungeonRun.Phase.TUTORIAL_CONTINUE:
			if run.showing_blight_hand():
				overlay.present(hint, blight_hand_targets(hud, run))
			else:
				overlay.present(summary_title(run), [], hud.get_node("EndingShade"))
		_:
			if hint.is_empty():
				overlay.present(&"")
			else:
				overlay.present(hint, spotlight_targets(hud, run, hint, card))

static func blight_hand_targets(hud, run: TutorialRun) -> Array[Control]:
	var index := run.battle.deck.hand.find(RunChoices.CORRUPTION)
	var meter: Control = hud.hero_statuses.get_node("Content/Row/Metrics").get_child(1)
	return [hud.demo_ending, hud.hand.get_child(index), meter]

static func spotlight_targets(hud, run: TutorialRun, hint: StringName, card: Control) -> Array[Control]:
	var targets: Array[Control] = []
	if card != null:
		targets.append(card)
	match hint:
		&"tutorial.opening":
			targets.append_array([hud.intent_card, hud.hand, hud.mulligan_action])
			for hand_card in hud.hand.get_children():
				targets.append(hand_card.get_node("MulliganPrice"))
		&"tutorial.guard":
			targets.append(hud.intent_card)
		&"tutorial.attack":
			targets.append(hud.turn_forecast)
		&"tutorial.resolve", &"tutorial.resolve_third", &"tutorial.vow_bonus":
			targets.append_array([hud.turn_forecast, hud.battle_actions.end_turn_button])
			if hint == &"tutorial.resolve_third":
				add_hand_targets(targets, hud.hand, run.battle.deck.hand)
				var meters: Control = hud.hero_statuses.get_node("Content/Row/Metrics")
				if meters.get_child_count() > 0:
					targets.append(meters.get_child(0))
			elif hint == &"tutorial.vow_bonus":
				var order := run.battle.prepared
				if hud.tutorial_effects.enabled:
					add_prepared_target(targets, hud.arena.staged, order.find("vow"))
				var attack_index := first_attack_index(order, order.find("vow") + 1)
				var attack: Control = hud.arena.staged[attack_index]
				targets.append_array([attack, attack.get_node("Forecast/Metrics/Empower"), hud.intent_card])
		&"tutorial.vow_attack", &"tutorial.reorder":
			var order := run.battle.prepared
			add_prepared_target(targets, hud.arena.staged, order.find("vow"))
			if hint == &"tutorial.reorder":
				add_prepared_target(targets, hud.arena.staged, first_attack_index(order))
		&"tutorial.prepared_block", &"tutorial.disrupt":
			targets.append_array([hud.enemy_statuses, hud.intent_card, hud.turn_forecast])
		&"tutorial.disrupted":
			targets.append_array([hud.turn_forecast, hud.battle_actions.end_turn_button])
			add_prepared_target(targets, hud.arena.staged, run.battle.prepared.find(DISRUPTION_CARD))
		&"tutorial.wave", &"tutorial.wave_blight":
			targets.append_array([hud.intent_card, hud.battle_actions.end_turn_button])
			add_hand_targets(targets, hud.hand, run.battle.deck.hand, TutorialRun.GUARD_CARD)
			if hint == &"tutorial.wave_blight":
				var blight_index := run.battle.deck.hand.find(RunChoices.CORRUPTION)
				if blight_index >= 0:
					targets.append(hud.hand.get_child(blight_index))
	if hud.tutorial_effects.step_source >= 0:
		add_prepared_target(targets, hud.arena.staged, hud.tutorial_effects.step_source)
		if hud.turn_forecast not in targets:
			targets.append(hud.turn_forecast)
	if hud.guardian_oath_effects.forecast_carry > 0:
		targets.append(hud.hero_effects)
	if hud.guardian_oath_effects.stage == hud.guardian_oath_effects.Stage.RECEIVED:
		targets.append(hud.hero_statuses)
	return targets

static func add_hand_targets(targets: Array[Control], hand: Control, ids: Array[String], card_id := "") -> void:
	for index in ids.size():
		var button := hand.get_child(index) as Button
		if not button.disabled and (card_id.is_empty() or ids[index] == card_id):
			targets.append(button)

static func add_prepared_target(targets: Array[Control], staged: Array[Button], index: int) -> void:
	if index >= 0 and index < staged.size():
		targets.append(staged[index])
