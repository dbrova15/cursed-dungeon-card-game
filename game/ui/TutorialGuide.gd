extends RefCounted

static func hand_step(run: TutorialRun) -> PackedStringArray:
	if not run.guided_turn():
		return PackedStringArray()
	var battle := run.battle
	if not run.is_guard_lesson():
		var blocked_enough: bool = BattlePreview.calculate(battle).result.hero_hp_lost < battle.player.hp
		var needs_block := not has_card(battle, "defend") or not blocked_enough
		if needs_block and can_prepare(battle, "defend"):
			var key := "tutorial.wave_extra_defend" if has_card(battle, "defend") else "tutorial.wave_defend"
			return PackedStringArray([key, "defend"])
		return PackedStringArray(["tutorial.wave_end"])
	if battle.round_number == 1 and not has_card(battle, "defend") and can_prepare(battle, "defend"):
		return PackedStringArray(["tutorial.guard", "defend"])
	if battle.round_number == 2 and not has_card(battle, "vow") and can_prepare(battle, "vow"):
		return PackedStringArray(["tutorial.vow", "vow"])
	if can_prepare(battle, "strike"):
		var action := "tutorial.attack_again" if has_card(battle, "strike") else "tutorial.attack"
		if battle.round_number == 2:
			action = "tutorial.attack_after_vow_again" if has_card(battle, "strike") else "tutorial.attack_after_vow"
		return PackedStringArray([action, "strike"])
	return PackedStringArray(["tutorial.resolve_vow" if battle.round_number == 2 else "tutorial.resolve"])

static func has_card(battle: DungeonBattle, id: String) -> bool:
	return id in battle.prepared

static func can_prepare(battle: DungeonBattle, id: String) -> bool:
	return id in battle.deck.hand and battle.player.can_pay_energy(Registry.get_card(id).cost)

static func summary_title(_run: TutorialRun) -> StringName:
	return &"tutorial.complete"

static func summary_text(_run: TutorialRun) -> Callable:
	return Localization.text.bind("tutorial.maze_complete")

static func loss_text(result: DungeonBattle.TurnResult, enemy_id: String) -> String:
	if result.periodic_hero_hp > 0:
		return Localization.text("tutorial.loss_periodic", {"hp": result.periodic_hero_hp})
	var action := ContentText.intent(enemy_id, result.intent_slot)
	if result.hero_block_used > 0:
		return Localization.text("tutorial.loss_block", {"action": action, "block": result.hero_block_used})
	return Localization.text("tutorial.loss_hit", {"action": action, "hp": result.hero_hp_lost})

static func is_end_turn_hint(hint: StringName) -> bool:
	return hint in [&"tutorial.resolve", &"tutorial.resolve_vow", &"tutorial.wave_end"]

static func spotlight(hud, run: TutorialRun, hint: StringName, card: Control) -> void:
	var overlay: TutorialSpotlight = hud.tutorial_spotlight
	match run.phase:
		DungeonRun.Phase.EVENT:
			overlay.present(StringName(run.current_room().id), [], hud.decision_popup.get_node("Shade"))
		DungeonRun.Phase.TUTORIAL_CONTINUE:
			overlay.present(summary_title(run) if run.is_complete() else &"tutorial.retry_battle",
				[], hud.get_node("EndingShade"))
		_:
			var targets: Array[Control] = []
			if card != null:
				targets.append(card)
			match hint:
				&"tutorial.opening":
					targets.append_array([hud.intent_card, hud.hand, hud.mulligan_action])
				&"tutorial.guard", &"tutorial.wave_defend", &"tutorial.wave_extra_defend":
					targets.append(hud.intent_card)
			if is_end_turn_hint(hint):
				targets.append(hud.battle_actions.end_turn_button)
				if hint == &"tutorial.resolve_vow":
					for card_view: Button in hud.arena.staged:
						targets.append(card_view)
						targets.append(card_view.get_node("PreparedOrder"))
				else:
					targets.append(hud.turn_forecast)
			overlay.present(hint, targets)
