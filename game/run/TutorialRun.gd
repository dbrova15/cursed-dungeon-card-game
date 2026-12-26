class_name TutorialRun
extends DungeonRun

const ROUTE_PATH := "res://game/data/dungeons/tutorial_route.json"
const GUARD_CARD := "defend"

var stream_result := Vector2i.ZERO
var lesson_rooms: Array[Dictionary] = []

func _init() -> void:
	super(true, "linear")

func start(run_seed: int, difficulty_id := "hardcore", character_id := CharacterCatalog.DEFAULT_ID) -> bool:
	if not GameRoot.ready_to_play or not Registry.is_character_available_in_demo(character_id):
		return false
	var scenario: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	var archetype := Registry.get_player_archetype(character_id)
	var opening_deck := DeckFactory.create_starting_deck(Registry, archetype.starting_deck, false)
	if not scenario is Array or not valid_route(scenario, opening_deck.draw_pile):
		push_error("Не вдалося завантажити маршрут навчання.")
		return false
	lesson_rooms.assign(scenario)
	stream_result = Vector2i.ZERO
	return super.start(run_seed, difficulty_id, character_id)

func valid_route(scenario: Array, available: Array[String]) -> bool:
	if scenario.is_empty() or not scenario.back() is Dictionary or scenario.back().get("kind") != "battle":
		return false
	var dungeon := Registry.get_dungeon("cursed_dungeon")
	for entry in scenario:
		if not entry is Dictionary or not entry.has_all(["kind", "id"]):
			return false
		if entry.kind == "event":
			if Registry.get_event(entry.id).is_empty():
				return false
		else:
			var extra: Variant = entry.get("extra_cards", [])
			if entry.kind != "battle" or not valid_cards(extra):
				return false
			available.append_array(extra)
			if not valid_turns(entry, available, dungeon):
				return false
	return true

func valid_turns(entry: Dictionary, available: Array[String], dungeon: Dictionary) -> bool:
	var enemy := Registry.get_enemy(entry.id)
	var turns: Variant = entry.get("turns")
	var hp: Variant = entry.get("hp", enemy.get("hp", 0))
	if enemy.is_empty() or not (hp is float or hp is int) or int(hp) <= 0 \
			or not turns is Array or turns.is_empty():
		return false
	for turn in turns:
		if not turn is Dictionary or not turn.has_all(["face", "hand"]) or not valid_cards(turn.hand):
			return false
		if int(turn.face) < 1 or int(turn.face) > enemy.actions.size():
			return false
		if turn.hand.size() != int(dungeon.hand_size) or not can_supply(turn.hand, available):
			return false
	if entry.has("blight_preview_hand"):
		var preview: Variant = entry.blight_preview_hand
		var preview_deck := available.duplicate()
		preview_deck.append(RunChoices.CORRUPTION)
		if not valid_cards(preview) or preview.size() != int(dungeon.hand_size) \
				or preview.count(RunChoices.CORRUPTION) != 1 \
				or not can_supply(preview, preview_deck):
			return false
	if not entry.has("opening_replacements"):
		return true
	var replacements: Variant = entry.opening_replacements
	if not valid_cards(replacements) or replacements.size() < mini(dungeon.mulligan_limit, dungeon.hand_size):
		return false
	var first_hand: Array = turns[0].hand
	var guards := first_hand.count(GUARD_CARD)
	return guards > 0 and replacements.slice(0, guards).has(GUARD_CARD) \
		and can_supply(first_hand + replacements, available)

func valid_cards(ids: Variant) -> bool:
	return ids is Array and ids.all(func(id: Variant) -> bool:
		return id is String and not Registry.get_card(id).is_empty())

func can_supply(ids: Array, available: Array[String]) -> bool:
	var remaining := available.duplicate()
	for id: String in ids:
		var index := remaining.find(id)
		if index < 0:
			return false
		remaining.remove_at(index)
	return true

func build_route() -> void:
	route = lesson_rooms.duplicate(true)
	reserve_enemy = ""

func encounter(id: String) -> void:
	var entry := current_room()
	cards.append_array(entry.get("extra_cards", []))
	super.encounter(id)
	if entry.has("hp"):
		battle.hp = int(entry.hp)
		battle.enemy = battle.enemy.merged({"hp": battle.hp}, true)

func roll_face() -> int:
	return int(current_room().turns[battle.round_number].face)

func finish_roll(token: int) -> void:
	if token != roll_id or phase != Phase.ROLL_INTENT:
		return
	var entry := current_room()
	var hand: Array = entry.turns[battle.round_number].hand.duplicate()
	if entry.get("show_corruption", false) and RunChoices.CORRUPTION in cards and not hand.is_empty():
		hand[hand.size() - 1] = RunChoices.CORRUPTION
	if not script_draw(hand):
		return
	var min_hp := int(entry.get("min_hero_hp", 0))
	if hero.hp < min_hp:
		hero.heal(min_hp - hero.hp)
	super.finish_roll(token)
	if phase == Phase.MULLIGAN:
		if entry.has("opening_replacements"):
			script_draw(entry.opening_replacements)
		else:
			battle.mulligan([])
			phase = Phase.PLAY

func script_draw(ids: Array) -> bool:
	var draw := battle.deck.draw_pile.duplicate()
	var discard := battle.deck.discard_pile.duplicate()
	var reserved: Array[String] = []
	for id: String in ids:
		var draw_index := draw.find(id)
		if draw_index >= 0:
			reserved.append(draw.pop_at(draw_index))
			continue
		var discard_index := discard.find(id)
		if discard_index < 0:
			push_error("Навчальна колода не містить потрібної карти: %s." % id)
			return false
		reserved.append(discard.pop_at(discard_index))
	reserved.reverse()
	draw.append_array(reserved)
	battle.deck.draw_pile.assign(draw)
	battle.deck.discard_pile.assign(discard)
	return true

func can_escape() -> bool:
	return false

func is_last_exchange() -> bool:
	return battle.round_number >= current_room().turns.size()

func is_complete() -> bool:
	return phase == Phase.TUTORIAL_CONTINUE and room == route.size() - 1 and not showing_blight_hand()

func showing_blight_hand() -> bool:
	return phase == Phase.TUTORIAL_CONTINUE and current_room().has("blight_preview_hand") \
		and RunChoices.CORRUPTION in battle.deck.hand

func resolve_exchange() -> void:
	battle.end_turn()
	if hero.hp == 0:
		phase = Phase.LOST
	elif is_last_exchange() or battle.hp == 0:
		phase = Phase.TUTORIAL_CONTINUE
		var preview: Array = current_room().get("blight_preview_hand", [])
		var result := battle.turn_history.back() as DungeonBattle.TurnResult
		if not preview.is_empty() and result.enemy_action_corruption_gained > 0 and script_draw(preview):
			battle.draw(preview.size())
	else:
		roll_intent()

func apply_command(action: String, arg: Variant) -> bool:
	if phase == Phase.TUTORIAL_CONTINUE and action == "tutorial_next" and not is_complete():
		if showing_blight_hand():
			battle.deck.discard_pile.append_array(battle.deck.hand)
			battle.deck.hand.clear()
		else:
			next_room()
		return true
	return super.apply_command(action, arg)

func apply_event_command(action: String, arg: Variant) -> bool:
	var hp_before := hero.hp
	var corruption_before := corruption_added_outside_battle
	if not super.apply_event_command(action, arg):
		return false
	stream_result = Vector2i(hero.hp - hp_before, corruption_added_outside_battle - corruption_before)
	return true
