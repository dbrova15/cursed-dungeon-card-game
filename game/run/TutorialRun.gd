class_name TutorialRun
extends DungeonRun

const Scenario := preload("res://game/run/TutorialMazeScenario.gd")
const LessonProgress := preload("res://game/run/maze/TutorialMazeProgress.gd")
const GUARD_CARD := Scenario.GUARD_CARD
const STREAM_LESSON := "dim_stream"

var stream_result := Vector2i.ZERO
var _lessons: Dictionary
var _scenario: Dictionary
var _active_lesson: Dictionary

func _init() -> void:
	super(true, "maze")

func start(run_seed: int, difficulty_id := "hardcore", character_id := CharacterCatalog.DEFAULT_ID) -> bool:
	if not GameRoot.ready_to_play or not Registry.difficulty_profiles.has(difficulty_id) \
			or not Registry.is_character_available_in_demo(character_id):
		return false
	var dungeon := Registry.get_dungeon("cursed_dungeon")
	var archetype := Registry.get_player_archetype(character_id)
	var opening_deck := DeckFactory.create_starting_deck(Registry, archetype.starting_deck, false)
	var lessons := Scenario.load_lessons(dungeon, opening_deck.draw_pile)
	var scenario := Scenario.load_map(dungeon, lessons)
	if scenario.is_empty():
		push_error("Не вдалося завантажити навчальний лабіринт.")
		return false
	_lessons = lessons
	_scenario = scenario
	_active_lesson = {}
	stream_result = Vector2i.ZERO
	return super.start(run_seed, difficulty_id, character_id)

func prepare_maze(run_rules: Dictionary, run_seed: int, risky: bool) -> MazeProgress:
	return LessonProgress.new(_scenario, run_rules, run_seed, risky)

func encode_maze_checkpoint() -> Dictionary:
	return {}

func is_guard_lesson() -> bool:
	return _active_lesson.get("id") == Scenario.GUARD_LESSON

func encounter(id: String) -> void:
	_active_lesson = _lessons[id]
	var entry := _active_lesson
	cards.append_array(entry.get("extra_cards", []))
	super.encounter(id)
	if entry.has("hp"):
		battle.hp = int(entry.hp)
		battle.enemy = battle.enemy.merged({"hp": battle.hp}, true)

func roll_face() -> int:
	return int(_active_lesson.turns[battle.round_number].face)

func finish_roll(token: int) -> void:
	if token != roll_id or phase != Phase.ROLL_INTENT:
		return
	var entry := _active_lesson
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
	return battle.round_number >= _active_lesson.turns.size()

func enter_maze_room(id: String, boss_confirmed: bool) -> bool:
	if not super.enter_maze_room(id, boss_confirmed):
		return false
	if (maze as LessonProgress).reached_exit():
		phase = Phase.TUTORIAL_CONTINUE
	return true

func is_complete() -> bool:
	return phase == Phase.TUTORIAL_CONTINUE and (maze as LessonProgress).reached_exit()

func showing_blight_hand() -> bool:
	return phase == Phase.TUTORIAL_CONTINUE and battle != null and _active_lesson.has("blight_preview_hand") \
		and RunChoices.CORRUPTION in battle.deck.hand

func resolve_exchange() -> void:
	battle.end_turn()
	if hero.hp == 0:
		phase = Phase.LOST
	elif is_last_exchange() or battle.hp == 0:
		phase = Phase.TUTORIAL_CONTINUE
		var preview: Array = _active_lesson.get("blight_preview_hand", [])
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
			_active_lesson = {}
			next_room()
		return true
	return super.apply_command(action, arg)

func apply_event_command(action: String, arg: Variant) -> bool:
	var at_stream: bool = current_room().id == STREAM_LESSON
	var hp_before := hero.hp
	var corruption_before := corruption_added_outside_battle
	if not super.apply_event_command(action, arg):
		return false
	if at_stream:
		stream_result = Vector2i(hero.hp - hp_before, corruption_added_outside_battle - corruption_before)
	return true
