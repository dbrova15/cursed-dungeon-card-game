extends RefCounted

static func run_state(run: DungeonRun) -> Dictionary:
	var copies := {}
	var attacks := 0
	var defenses := 0
	for id in run.cards:
		copies[id] = int(copies.get(id, 0)) + 1
		var model := Registry.get_card(id)
		attacks += int(model.card_type == "attack")
		defenses += int(model.effects.has("block"))
	return {
		"hp": run.hero.hp, "hp_max": run.hero.hp_max, "room": run.room + 1,
		"rooms": run.route.size(), "cards": copies, "deck_size": run.cards.size(),
		"corruption": int(copies.get("corruption", 0)), "attacks": attacks, "defenses": defenses,
	}

static func battle_state(run: DungeonRun, v13 := false) -> Dictionary:
	var view := run_state(run)
	var battle := run.battle
	var hand: Array[Dictionary] = []
	for id in battle.deck.hand:
		hand.append(card(id))
	var worst_response := EnemyIntent.resolve_exchange(battle.intent, int(battle.intent.get("block_threshold", 0)), true)
	if v13:
		worst_response = battle.response_for(worst_response)
		view.statuses = battle.status_state()
		view.preparation = battle.prepared_bonus()
		view.hero_tick_due = 0
		var status := DungeonBattle.Statuses.FLESH_ROT
		if battle.statuses != null and battle.statuses.count(status) > 0:
			view.hero_tick_due = battle.statuses.tick_damage(status)
		if not battle.status_tuning.is_empty():
			view.status_tuning = battle.status_tuning
		view.preparation_possible = battle.enemy.actions.any(func(action: Dictionary) -> bool: return action.has("prepare"))
	view.merge({
		"hand": hand, "enemy_hp": battle.hp, "enemy_max": int(battle.enemy.hp),
		"enemy_block": battle.block, "block": run.hero.block, "energy": run.hero.energy,
		"incoming": EnemyIntent.total_damage(worst_response), "intent": battle.intent.duplicate(true),
		"boss_phase": "I" if battle.seal else "II" if battle.enemy.get("boss", false) else "",
		"escape_cost": run.escape_price() if run.can_escape() else 0, "can_escape": run.can_escape(),
		"carry": battle.carry, "round": battle.round_number,
		"supply": battle.deck.draw_pile.size() + battle.deck.discard_pile.size(),
	})
	return view

static func card(id: String) -> Dictionary:
	var model := Registry.get_card(id)
	return {"id": id, "type": model.card_type, "cost": int(model.cost), "effects": model.effects.duplicate(true)}

static func event_options(run: DungeonRun) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var event := Registry.get_event(run.current_room().id)
	for id: String in run.event_choice_ids():
		var effects: Dictionary = event.choices[id].effects
		if RunChoices.unavailable(effects, run.hero, run.cards, run.profile).is_empty():
			result.append({"id": id, "effect": effect_view(run, effects)})
	return result

static func reward_options(run: DungeonRun, blind_short := false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in run.reward_ids.size():
		if blind_short or run.reward_ids.size() == 3:
			result.append({"slot": index})
			continue
		var id := run.reward_ids[index]
		if run.reward_available(id):
			result.append({"slot": index, "id": id, "effect": effect_view(run, Registry.get_reward(id).effects)})
	return result

static func effect_view(run: DungeonRun, effects: Dictionary) -> Dictionary:
	var values := RunChoices.effect_values(effects, run.hero, run.profile, run.difficulty, run.cards)
	var candidates := RunChoices.candidates(run.cards, effects)
	values.targets = []
	for index in candidates:
		values.targets.append(card(run.cards[index]))
	if effects.has("card"):
		values.gained_card = card(effects.card)
	return values

static func target_options(run: DungeonRun) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in RunChoices.candidates(run.cards, run.selection_effects):
		result.append({"index": index, "card": card(run.cards[index])})
	return result

static func mulligan_options(battle: DungeonBattle) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for mask in 1 << battle.deck.hand.size():
		var indices: Array[int] = []
		for index in battle.deck.hand.size():
			if mask & (1 << index):
				indices.append(index)
		var preview := battle.mulligan_preview(indices)
		if preview.reason.is_empty():
			options.append({"indices": indices, "price": int(preview.cost),
				"free": int(preview.free), "corruption": int(preview.corruption)})
	return options

static func mulligan_state(run: DungeonRun, v13 := false) -> Dictionary:
	var view := battle_state(run, v13)
	var models := {}
	for id: String in view.cards:
		models[id] = card(id)
	view.deck_models = models
	return view
