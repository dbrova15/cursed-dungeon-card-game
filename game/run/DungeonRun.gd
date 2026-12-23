class_name DungeonRun
extends RefCounted

signal choice_effects_applied(healed: int, corruption_removed: int)

enum Phase { START, ROLL_INTENT, MULLIGAN, PLAY, ESCAPE, REWARD, EVENT, TARGET, WON, LOST, TUTORIAL_CONTINUE }

const DICE_FACE_COUNT := 6
const INTENT_FACES_PER_ACTION := 2
const MAX_INTENT_STREAK := 2
const RewardPositions := preload("res://game/run/RewardPositions.gd")
const LAB_INTENT_COUNT := 5

var phase := Phase.START
var archetype_id := CharacterCatalog.DEFAULT_ID
var hero: PlayerState
var cards: Array[String] = []
var corruption_added_outside_battle := 0
var battle: DungeonBattle
var room := -1
var route: Array[Dictionary] = []
var reserve_enemy := ""
var rules: Dictionary
var oath: Dictionary
var difficulty := "normal"
var profile: Dictionary
var rng := RandomNumberGenerator.new()
var face := 1
var roll_id := 0
var last_intent_action := -1
var intent_streak := 0
var revision := 0
var modifiers: Dictionary
var equipment: Array[String] = []
var reward_ids: Array[String] = []
var reward_source := ""
var selection_effects: Dictionary
var selection_origin := Phase.START
var selection_id := ""
var selection_forced := false
var notices: Array[Dictionary] = []
var observe_metrics := false
var observe_reward_pool := false
var metrics_trace: Array[Dictionary] = []
var _confirm_forced_events: bool

func _init(confirm_forced_events := false) -> void:
	_confirm_forced_events = confirm_forced_events

func start(run_seed: int, difficulty_id := "normal", character_id := CharacterCatalog.DEFAULT_ID) -> bool:
	if not GameRoot.ready_to_play or not Registry.difficulty_profiles.has(difficulty_id) \
			or not Registry.is_character_available_in_demo(character_id):
		return false
	rng.seed = run_seed
	archetype_id = character_id
	var created := PlayerFactory.create_from_archetype(Registry, archetype_id)
	hero = created.player
	cards = DeckFactory.create_starting_deck(Registry, created.starting_deck, false).draw_pile
	corruption_added_outside_battle = 0
	oath = Registry.get_oath(created.starting_oath_id)
	rules = Registry.get_dungeon("cursed_dungeon")
	difficulty = difficulty_id
	profile = Registry.difficulty_profiles[difficulty]
	build_route()
	room = -1
	modifiers = {}
	equipment.clear()
	reward_ids.clear()
	reward_source = ""
	clear_selection()
	notices.clear()
	metrics_trace.clear()
	next_room()
	revision += 1
	return true

func build_route() -> void:
	var generated := RouteGenerator.generate(rules, profile, rng)
	route = generated.rooms
	reserve_enemy = generated.reserve

func current_room() -> Dictionary:
	return route[room] if room >= 0 and room < route.size() else {}

func next_room() -> void:
	if observe_metrics and room >= 0:
		metrics_trace.append({
			"kind": "room", "room": room + 1, "id": current_room().id,
			"cards": cards.size(), "corruption": cards.count(RunChoices.CORRUPTION),
		})
	room += 1
	battle = null
	reward_ids.clear()
	reward_source = ""
	hero.phase = PlayerState.Phase.EXPLORE
	var entry := current_room()
	if entry.kind == "event":
		enter_event(Registry.get_event(entry.id), entry.risky)
	else:
		encounter(entry.id)

func encounter(id: String) -> void:
	var reduction := 0
	for reward_id in equipment:
		reduction += int(Registry.get_reward(reward_id).effects.first_hit_reduction)
	battle = DungeonBattle.new(hero, cards, Registry.get_enemy(id), rng, rules, oath.carry, profile, modifiers, reduction)
	battle.observe_metrics = observe_metrics
	battle.observe_feedback = rules.has("reward_positions") and not observe_metrics
	modifiers = {}
	last_intent_action = -1
	intent_streak = 0
	roll_intent()

func roll_intent() -> void:
	phase = Phase.ROLL_INTENT
	roll_id += 1
	face = roll_face()

func roll_face() -> int:
	var capped := intent_streak >= MAX_INTENT_STREAK
	if battle.enemy.actions.size() == LAB_INTENT_COUNT:
		var rolled := rng.randi_range(1, DICE_FACE_COUNT)
		while rolled > LAB_INTENT_COUNT or (capped and rolled - 1 == last_intent_action):
			rolled = rng.randi_range(1, DICE_FACE_COUNT)
		return rolled
	var rolled := rng.randi_range(1, DICE_FACE_COUNT - INTENT_FACES_PER_ACTION if capped else DICE_FACE_COUNT)
	if capped and rolled > last_intent_action * INTENT_FACES_PER_ACTION:
		rolled += INTENT_FACES_PER_ACTION
	return rolled

func finish_roll(token: int) -> void:
	if token != roll_id or phase != Phase.ROLL_INTENT:
		return
	var action := (face - 1) >> 1
	if battle.enemy.actions.size() == LAB_INTENT_COUNT:
		if face < 1 or face > LAB_INTENT_COUNT or (intent_streak >= MAX_INTENT_STREAK and face - 1 == last_intent_action):
			return
		action = face - 1
	intent_streak = intent_streak + 1 if action == last_intent_action else 1
	last_intent_action = action
	battle.begin_turn(action)
	phase = Phase.MULLIGAN if battle.round_number == 1 else Phase.PLAY
	revision += 1

func can_escape() -> bool:
	return battle != null and not battle.enemy.get("boss", false)

func escape_price() -> int:
	return int(profile.escape_corruption) + int(battle.enemy.get("escape_extra", 0))

func command(action: String, arg: Variant, version: int) -> bool:
	if version != revision or not apply_command(action, arg):
		return false
	revision += 1
	return true

func apply_command(action: String, arg: Variant) -> bool:
	match phase:
		Phase.MULLIGAN:
			if action == "keep" and arg is Array and battle.mulligan(arg):
				phase = Phase.PLAY
				notices.clear()
				return true
		Phase.PLAY:
			match action:
				"card":
					if arg is int and battle.prepare(arg):
						if observe_metrics:
							metrics_trace.append({"kind": "prepare", "id": battle.prepared.back()})
						return true
				"undo":
					if arg is int and battle.undo(arg):
						if observe_metrics:
							metrics_trace.append({"kind": "undo", "id": battle.deck.hand.back()})
						return true
				"end":
					resolve_exchange()
					return true
				"escape":
					if can_escape():
						phase = Phase.ESCAPE
						return true
		Phase.ESCAPE:
			if action == "cancel":
				phase = Phase.PLAY
				return true
			if action == "flee":
				var price := escape_price()
				add_corruption(price)
				if observe_metrics:
					metrics_trace.append({"kind": "escape", "id": battle.enemy.id, "corruption": price,
						"room": room + 1, "hp": hero.hp})
				battle.clear_temporary("escape")
				next_room()
				return true
		Phase.EVENT:
			return apply_event_command(action, arg)
		Phase.REWARD:
			if action == "reward" and arg is String and arg in reward_ids and reward_available(arg):
				return choose(Registry.get_reward(arg), arg, Phase.REWARD, false)
		Phase.TARGET:
			if action == "target" and arg is Array:
				return confirm_targets(arg)
			if action == "back" and not selection_forced:
				phase = selection_origin
				clear_selection()
				return true
	return false

func resolve_exchange() -> void:
	battle.end_turn()
	if hero.hp == 0:
		phase = Phase.LOST
	elif battle.hp == 0:
		if battle.enemy.get("boss", false):
			phase = Phase.WON
		else:
			open_rewards("battle")
	else:
		roll_intent()

func enter_event(event: Dictionary, risky: bool) -> void:
	phase = Phase.EVENT
	if observe_metrics:
		var unavailable := {}
		for id: String in event.choices:
			var reason := RunChoices.unavailable(event.choices[id].effects, hero, cards, profile)
			if id not in event_choice_ids():
				unavailable[id] = "difficulty"
			elif not reason.is_empty():
				unavailable[id] = reason.kind
		metrics_trace.append({"kind": "event_enter", "id": event.id, "room": room + 1,
			"risky": risky, "unavailable": unavailable})
	if risky and not _confirm_forced_events:
		resolve_forced_event(event)

func needs_forced_event_confirmation() -> bool:
	return _confirm_forced_events and phase == Phase.EVENT and current_room().get("risky", false)

func apply_event_command(action: String, arg: Variant) -> bool:
	var event := Registry.get_event(current_room().id)
	if needs_forced_event_confirmation():
		return action == "confirm_event" and resolve_forced_event(event)
	if action != "event" or not arg is String or arg not in event_choice_ids():
		return false
	return choose(event.choices[arg], arg, Phase.EVENT, false)

func forced_event_preview(event: Dictionary) -> Dictionary:
	var cause := RunChoices.unavailable(event.choices[event.forced].effects, hero, cards, profile)
	var choice_id: String = event.forced if cause.is_empty() else event.fallback
	return {
		"kind": "event",
		"event_id": event.id,
		"choice_id": choice_id,
		"cause": cause,
		"values": RunChoices.effect_values(event.choices[choice_id].effects, hero, profile, difficulty, cards),
	}

func resolve_forced_event(event: Dictionary) -> bool:
	var outcome := forced_event_preview(event)
	if observe_metrics and not outcome.cause.is_empty():
		metrics_trace.append({"kind": "event_fallback", "id": event.id, "room": room + 1,
			"choice": outcome.choice_id, "unavailable": outcome.cause.kind})
	notices.append(outcome)
	return choose(event.choices[outcome.choice_id], outcome.choice_id, Phase.EVENT, true)

func event_choice_ids() -> Array:
	var event := Registry.get_event(current_room().id)
	var ids: Array = event.choices.keys()
	if event.get("safe_only_easy", false) and not profile.safe_event_exit_required:
		ids.erase(event.safe)
	return ids

func choose(choice: Dictionary, choice_id: String, origin: Phase, forced: bool) -> bool:
	var effects: Dictionary = choice.effects
	if not RunChoices.unavailable(effects, hero, cards, profile).is_empty():
		return false
	if effects.get("remove") == RunChoices.CORRUPTION:
		var indices := RunChoices.corruption_targets(cards, effects)
		if not forced:
			notices.append({
				"kind": "cleansing",
				"source": "event" if origin == Phase.EVENT else "reward",
				"id": current_room().id if origin == Phase.EVENT else choice_id,
				"count": indices.size(),
				"hp_cost": RunChoices.cost(effects, profile),
			})
		apply_removal(indices, effects, choice_id, origin, forced)
		return true
	if effects.has("remove"):
		selection_effects = effects
		selection_origin = origin
		selection_id = choice_id
		selection_forced = forced
		phase = Phase.TARGET
	else:
		if choice.get("type") == "passive":
			equipment.append(choice.id)
		apply_choice(effects, choice_id, origin, forced)
	return true

func confirm_targets(indices: Array) -> bool:
	if (selection_effects.get("remove") == RunChoices.CORRUPTION
			or not RunChoices.unavailable(selection_effects, hero, cards, profile).is_empty()
			or not RunChoices.valid_targets(indices, cards, selection_effects)):
		return false
	apply_removal(indices, selection_effects, selection_id, selection_origin, selection_forced)
	return true

func apply_removal(indices: Array, effects: Dictionary, choice_id: String, origin: Phase, forced: bool) -> void:
	var descending := indices.duplicate()
	descending.sort()
	descending.reverse()
	var removed: Array[String] = []
	var corruption_removed := 0
	for index in descending:
		if cards[index] == RunChoices.CORRUPTION:
			corruption_removed += 1
		if observe_metrics:
			removed.append(cards[index])
		cards.remove_at(index)
	clear_selection()
	apply_choice(effects, choice_id, origin, forced, removed, corruption_removed)

func clear_selection() -> void:
	selection_effects = {}
	selection_origin = Phase.START
	selection_id = ""
	selection_forced = false

func apply_choice(effects: Dictionary, choice_id: String, origin: Phase, forced: bool,
		removed: Array[String] = [], corruption_removed := 0) -> void:
	var cost := RunChoices.cost(effects, profile)
	hero.hp -= cost
	var hp_after_cost := hero.hp
	hero.heal(effects.get("heal", 0))
	var healed := hero.hp - hp_after_cost
	var corruption := RunChoices.corruption(effects, difficulty)
	add_corruption(corruption)
	if effects.has("card"):
		cards.append(effects.card)
	var source := {}
	for field in ["energy_first", "energy_second", "attack_modifier"]:
		if effects.has(field):
			modifiers[field] = int(modifiers.get(field, 0)) + int(effects[field])
			source[field] = int(effects[field])
	if not source.is_empty():
		source.id = current_room().id
		if not modifiers.has("sources"):
			modifiers.sources = []
		modifiers.sources.append(source)
	if observe_metrics:
		metrics_trace.append({"kind": "event" if origin == Phase.EVENT else "reward",
			"id": current_room().id if origin == Phase.EVENT else choice_id,
			"choice": choice_id, "room": room + 1, "forced": forced, "hp_cost": cost,
			"heal": healed, "corruption": corruption, "removed": removed,
			"card": effects.get("card", ""), "modifiers": source,
			"encounter": effects.has("encounter"), "offers_reward": effects.has("reward")})
	if effects.has("encounter"):
		encounter(reserve_enemy)
	elif effects.has("reward"):
		open_rewards("diary")
	else:
		next_room()
	if healed > 0 or corruption_removed > 0:
		choice_effects_applied.emit(healed, corruption_removed)

func add_corruption(count: int) -> void:
	for unused in count:
		cards.append(RunChoices.CORRUPTION)
		corruption_added_outside_battle += 1

func reward_available(id: String) -> bool:
	return reward_unavailable(id).is_empty()

func reward_unavailable(id: String) -> String:
	var prize := Registry.get_reward(id)
	if id in equipment:
		return "equipped"
	if prize.is_empty():
		return "unknown"
	return str(RunChoices.unavailable(prize.effects, hero, cards, profile).get("kind", ""))

func open_rewards(source: String) -> void:
	var available: Array = rules.rewards.filter(reward_available)
	var count := int(rules.reward_choices)
	if rules.has("reward_positions") and available.size() >= count:
		var positions := RewardPositions.eligible(rules.reward_positions, available)
		reward_ids.assign(RewardPositions.draw(positions, count, rng))
	else:
		reward_ids.assign(RouteGenerator.sample(available, count, rng) if available.size() > count else available)
	if observe_metrics:
		var offer := {"kind": "offer", "source": source, "room": room + 1,
			"available": available, "offered": reward_ids.duplicate()}
		if observe_reward_pool:
			var filtered := {}
			for id: String in rules.rewards:
				if id not in available:
					filtered[id] = reward_unavailable(id)
			offer.filtered = filtered
		metrics_trace.append(offer)
	reward_source = source
	if reward_ids.is_empty():
		notices.append({"kind": "no_rewards"})
		next_room()
	else:
		phase = Phase.REWARD
