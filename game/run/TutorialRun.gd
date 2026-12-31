class_name TutorialRun
extends DungeonRun

const Scenario := preload("res://game/run/TutorialMazeScenario.gd")
const LessonProgress := preload("res://game/run/maze/TutorialMazeProgress.gd")
const GUARD_CARD := Scenario.GUARD_CARD
const Lessons := preload("res://game/run/TutorialLessons.gd")
var _lessons: Dictionary
var _scenario: Dictionary
var _active_lesson: Dictionary
var lessons := Lessons.new()
var loss_result: DungeonBattle.TurnResult
var _opening_hp := 0
var _opening_cards: Array[String] = []
var _opening_modifiers: Dictionary

func _init() -> void:
	super(true, "maze")

func start(run_seed: int, difficulty_id := "hardcore", character_id := CharacterCatalog.DEFAULT_ID) -> bool:
	if not GameRoot.ready_to_play or not Registry.difficulty_profiles.has(difficulty_id) \
			or not Registry.is_character_available_in_demo(character_id):
		return false
	var dungeon := Registry.get_dungeon("cursed_dungeon")
	var archetype := Registry.get_player_archetype(character_id)
	var opening_deck := DeckFactory.create_starting_deck(Registry, archetype.starting_deck, false)
	var authored := Scenario.load_lessons(dungeon, opening_deck.draw_pile)
	var scenario := Scenario.load_map(dungeon, authored)
	if scenario.is_empty():
		push_error("Не вдалося завантажити навчальний лабіринт.")
		return false
	_lessons = authored
	_scenario = scenario
	_active_lesson = {}
	lessons = Lessons.new()
	loss_result = null
	return super.start(run_seed, difficulty_id, character_id)

func prepare_maze(run_rules: Dictionary, run_seed: int, risky: bool) -> MazeProgress:
	return LessonProgress.new(_scenario, run_rules, run_seed, risky)

func encode_maze_checkpoint() -> Dictionary:
	return {}

func is_guard_lesson() -> bool:
	return _active_lesson.get("id") == Scenario.GUARD_LESSON

func encounter(id: String) -> void:
	_active_lesson = _lessons[id]
	lessons.coach(&"")
	_opening_hp = hero.hp
	_opening_cards.assign(cards)
	_opening_modifiers = modifiers.duplicate(true)
	super.encounter(id)
	battle.hp = int(_active_lesson.start_hp)

func roll_face() -> int:
	var turns: Array = _active_lesson.turns
	return int(turns[battle.round_number].face) if battle.round_number < turns.size() else super.roll_face()

func finish_roll(token: int) -> void:
	if token != roll_id or phase != Phase.ROLL_INTENT:
		return
	var turns: Array = _active_lesson.turns
	if battle.round_number < turns.size():
		var hand: Array = turns[battle.round_number].hand.duplicate()
		if _active_lesson.get("show_corruption", false) and RunChoices.CORRUPTION in cards:
			hand[hand.size() - 1] = RunChoices.CORRUPTION
		script_draw(hand)
	super.finish_roll(token)
	if phase == Phase.MULLIGAN:
		if _active_lesson.has("opening_replacements"):
			script_draw(_active_lesson.opening_replacements)
		else:
			battle.mulligan([])
			phase = Phase.PLAY

func guided_turn() -> bool:
	return battle != null and battle.round_number in range(1, int(_active_lesson.get("guided_turns", 0)) + 1)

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
	return battle.hp <= 0 or hero.hp <= 0

func enter_maze_room(id: String, boss_confirmed: bool) -> bool:
	if not super.enter_maze_room(id, boss_confirmed):
		return false
	if (maze as LessonProgress).reached_exit():
		phase = Phase.TUTORIAL_CONTINUE
	return true

func is_complete() -> bool:
	return phase == Phase.TUTORIAL_CONTINUE and (maze as LessonProgress).reached_exit()

func enter_event(event: Dictionary, risky: bool) -> void:
	lessons.enter_event(event.id)
	super.enter_event(event, risky)

func resolve_exchange() -> void:
	super.resolve_exchange()
	if phase == Phase.LOST:
		loss_result = battle.turn_history.back()
		phase = Phase.TUTORIAL_CONTINUE

func pick_rewards(source: String, available: Array) -> Array:
	if source == "battle":
		return _active_lesson.rewards.filter(reward_available)
	if source == "diary":
		return _lessons[Lessons.DIARY].rewards.filter(reward_available)
	return super.pick_rewards(source, available)

func open_rewards(source: String) -> void:
	super.open_rewards(source)
	if source == "battle" and phase == Phase.REWARD and not lessons.seen(Lessons.FIRST_REWARD):
		lessons.first_reward_room = interaction_key()
		lessons.mark(Lessons.FIRST_REWARD)

func apply_command(action: String, arg: Variant) -> bool:
	if phase == Phase.TUTORIAL_CONTINUE and action == "tutorial_retry" and loss_result != null:
		var enemy_id: String = battle.enemy.id
		loss_result = null
		hero.hp = _opening_hp
		cards.assign(_opening_cards)
		modifiers = _opening_modifiers.duplicate(true)
		notices.clear()
		maze.interaction().outcome = ""
		encounter(enemy_id)
		return true
	return super.apply_command(action, arg)
