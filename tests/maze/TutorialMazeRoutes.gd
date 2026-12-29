extends RefCounted

const GUIDE := preload("res://game/ui/TutorialGuide.gd")
const Scenario := preload("res://game/run/TutorialMazeScenario.gd")
const Phase := DungeonRun.Phase
const GUARD := "r_1_0"
const STREAM := "r_2_0"
const ENTRANCE := "r_0_0"
const TEMPLE := "r_2_1"
const WHISPER := "r_1_1"

var check: Callable

func _init(assertion: Callable) -> void:
	check = assertion

func verify() -> void:
	verify_scenario_validation()
	verify_opening_replacements()
	verify_guard_survival()
	verify_low_health_wave()
	verify_route("drink", true)
	verify_route("detour", false)
	verify_reverse_route()
	verify_early_return()
	verify_all_paths()

func verify_scenario_validation() -> void:
	var dungeon := Registry.get_dungeon("cursed_dungeon")
	var archetype := Registry.get_player_archetype(CharacterCatalog.DEFAULT_ID)
	var deck := DeckFactory.create_starting_deck(Registry, archetype.starting_deck, false)
	var lessons := Scenario.load_lessons(dungeon, deck.draw_pile)
	var layout := Registry.read_object(Scenario.MAP_PATH)
	check.call(not Scenario.build_map(layout, dungeon.maze, lessons).is_empty(), "Навчальна карта й посилання валідні")
	var invalid := layout.duplicate(true)
	invalid.steps[1].cell = [3, 0]
	check.call(Scenario.build_map(invalid, dungeon.maze, lessons).is_empty(), "Несуміжний прохід відхилено")
	invalid = layout.duplicate(true)
	invalid.steps[3].encounter = "missing_tutorial_event"
	check.call(Scenario.build_map(invalid, dungeon.maze, lessons).is_empty(), "Відсутню подію відхилено")
	invalid = layout.duplicate(true)
	invalid.steps[-1].face = 6
	check.call(Scenario.build_map(invalid, dungeon.maze, lessons).is_empty(), "Повторний кидок має означати порожню кімнату")

func verify_low_health_wave() -> void:
	var run := TutorialRun.new()
	if not check.call(run.start(71, "hardcore") and enter_room(run, GUARD, 1), "Запустився сценарій з мінімальним здоров’ям"):
		return
	run.finish_roll(run.roll_id)
	check.call(run.command("keep", [0, 1, 2, 3, 4], run.revision), "Можна витратити HP на повну заміну")
	for exchange in 3:
		check.call(run.command("end", null, run.revision), "Хід зі Сторожем можна завершити без карт")
		if exchange < 2:
			run.finish_roll(run.roll_id)
	check.call(run.hero.hp == 5 and run.command("tutorial_next", null, run.revision)
		and enter_room(run, STREAM) and run.command("event", "detour", run.revision) and run.hero.hp == 5,
		"Оминути Струмок можна з п’ятьма HP")
	if not check.call(enter_room(run, TEMPLE, 5) and not run.command("event", "pray", run.revision)
		and run.command("event", "leave", run.revision) and run.hero.hp == 5
		and enter_room(run, WHISPER, 3), "Без Скверни молитва недоступна, можна пройти повз"):
		return
	run.finish_roll(run.roll_id)
	check.call(run.hero.hp == 10 and run.command("end", null, run.revision)
		and run.hero.hp == 1 and run.showing_blight_hand(),
		"Навіть після найбільших втрат герой переживає Хвилю та бачить Скверну")

func verify_opening_replacements() -> void:
	var opening := ["defend", "strike", "defend", "lunge", "guarded_step"]
	var replacements := ["strike", "defend", "guarded_step", "lunge", "vow"]
	for mask in range(1 << opening.size()):
		var selected: Array[int] = []
		var kept: Array[String] = []
		for index in opening.size():
			if mask & (1 << index):
				selected.append(index)
			else:
				kept.append(opening[index])
		var expected := kept + replacements.slice(0, selected.size())
		for seed_value in [0, 71]:
			var run := TutorialRun.new()
			if not check.call(run.start(seed_value, "hardcore") and enter_room(run, GUARD, 1), "Запустилося навчання для заміни"):
				continue
			run.finish_roll(run.roll_id)
			check.call(run.battle.deck.hand == opening, "Роздача однакова для різних seed")
			check.call(run.command("keep", selected, run.revision) and run.battle.deck.hand == expected
				and run.battle.deck.total_cards() == run.cards.size()
				and GUIDE.hand_step(run) == PackedStringArray(["tutorial.guard", "defend"]),
				"Детермінована заміна й підказка Захисту · набір %d, seed %d" % [mask, seed_value])

func verify_guard_survival() -> void:
	var run := TutorialRun.new()
	if not check.call(run.start(9, "hardcore") and enter_room(run, GUARD, 1), "Запустився сценарій із ранніми атаками"):
		return
	run.finish_roll(run.roll_id)
	check.call(run.command("keep", [0], run.revision) and prepare(run, "strike")
		and prepare(run, "strike") and prepare(run, "lunge"), "На першому ході підготовлено три атаки")
	check.call(run.command("end", null, run.revision), "Завершено перший наступ")
	run.finish_roll(run.roll_id)
	check.call(prepare(run, "vow") and prepare(run, "strike") and prepare(run, "strike")
		and run.command("end", null, run.revision) and run.phase == Phase.ROLL_INTENT,
		"Після двох сильних ходів Сторож доживає до уроку про підготовку")
	run.finish_roll(run.roll_id)
	check.call(run.battle.round_number == 3 and run.battle.hp == 8
		and run.battle.deck.hand == ["lunge", "lab_interrupting_strike", "defend", "strike", "guarded_step"],
		"Третій хід отримує ту саму руку після агресивної гри")

func verify_route(choice: String, block_wave: bool) -> void:
	var run := TutorialRun.new()
	if not check.call(run.start(71, "hardcore"), "Навчальний маршрут завантажився"):
		return
	check.call(run.phase == Phase.EXPLORATION and run.maze.current_id == run.maze.level.entrance_id
		and run.get_visible_map().nodes.size() == 2 and run.encode_maze_checkpoint().is_empty(),
		"Початок біля входу, на мапі лише сусідній маркер")
	if not check.call(enter_room(run, GUARD, 1) and run.battle.enemy.id == "enemy_rotting_guard"
		and run.face == 1 and run.hero.hp == 32, "Перший намір Сторожа зафіксовано"):
		return
	run.finish_roll(run.roll_id - 1)
	check.call(run.phase == Phase.ROLL_INTENT and run.battle.deck.hand.is_empty(), "Старий кидок не роздає карти")
	run.finish_roll(run.roll_id)
	check.call(run.phase == Phase.MULLIGAN and run.battle.deck.hand.size() == 5, "Стартова рука на п’ять карт")
	check.call(run.command("keep", [1], run.revision) and run.hero.hp == 32, "Доступна безкоштовна заміна")
	check.call(prepare(run, "defend") and prepare(run, "strike") and run.hero.energy == 1,
		"Захист і атака коштують по одній енергії")
	check.call(prepare(run, "defend") and run.battle.prepared.size() == 3 and run.hero.energy == 0,
		"За три енергії можна підготувати три карти по одній")
	check.call(not prepare(run, "guarded_step") and run.command("undo", 2, run.revision),
		"Четверта карта потребує енергії, третю можна повернути")
	check.call(run.command("end", null, run.revision) and run.phase == Phase.ROLL_INTENT and run.face == 4,
		"Після першого обміну відкривається другий намір")
	check.call(run.hero.hp == 30 and run.battle.hp == 34, "Захист поглинає 5 із 7 шкоди")
	run.finish_roll(run.roll_id)
	check.call(run.battle.round_number == 2 and run.hero.energy == 3
		and run.battle.deck.hand == ["vow", "strike", "defend", "strike", "guarded_step"],
		"Другий хід завжди роздає Обітницю й атаки")
	check.call(prepare(run, "strike") and prepare(run, "vow"), "Можна підготувати атаку першою")
	var wrong_order := BattlePreview.calculate(run.battle)
	check.call(wrong_order.result.enemy_hp_lost == 6 and wrong_order.result.unused_empower == 3,
		"Обітниця після атаки лишає бонус невитраченим")
	check.call(run.command("undo", 0, run.revision) and prepare(run, "strike")
		and BattlePreview.calculate(run.battle).result.enemy_hp_lost == 9, "Зміна порядку дає +3 шкоди")
	check.call(run.command("end", null, run.revision) and run.phase == Phase.ROLL_INTENT
		and run.battle.block == 6 and run.battle.prepared_bonus().damage == 4,
		"Бойова стійка залишає 6 блоку й готує +4 шкоди")
	run.finish_roll(run.roll_id)
	check.call(run.battle.deck.hand == ["lunge", "lab_interrupting_strike", "defend", "strike", "guarded_step"]
		and run.battle.incoming_damage() == 11, "Третя рука й посилена атака визначені сценарієм")
	check.call(prepare(run, "lab_interrupting_strike"), "Можна підготувати Зрив замаху першим")
	var through_block := BattlePreview.calculate(run.battle, [], true)
	check.call(through_block.result.card_effects[0].disrupted and through_block.result.enemy_hp_lost == 0,
		"Зрив скасовує підготовку, навіть якщо всі 5 шкоди поглинув блок")
	check.call(run.command("undo", 0, run.revision) and prepare(run, "lunge"),
		"Можна відновити підготовку карт з Випаду")
	var lunge_forecast := BattlePreview.calculate(run.battle, [], true)
	check.call(lunge_forecast.result.attacks[0].vs_block == 3 and lunge_forecast.result.enemy_hp_lost == 2
		and EnemyIntent.total_damage(lunge_forecast.result.response) == 11,
		"Випад дає 8 проти 6 блоку, атака Сторожа ще посилена")
	check.call(prepare(run, "lab_interrupting_strike") and prepare(run, "defend"),
		"Зрив замаху й Захист можна додати після Випаду")
	var disrupted := BattlePreview.calculate(run.battle, [], true)
	check.call(EnemyIntent.total_damage(disrupted.result.response) == 7
		and disrupted.result.card_effects[1].disrupted and run.battle.incoming_damage() == 11,
		"Прогноз показує 7 замість 11 і зберігає живий стан до кінця ходу")
	check.call(run.command("end", null, run.revision) and run.phase == Phase.TUTORIAL_CONTINUE
		and run.battle.hp > 0 and run.battle.turn_history.size() == 3 and run.reward_ids.is_empty()
		and run.battle.prepared_bonus().is_empty() and run.hero.hp == 30,
		"Фактичний зрив збігається з прогнозом, урок переходить далі зі Сторожем живим")
	check.call(not run.command("tutorial_next", null, run.revision - 1), "Далі ігнорує застарілу дію")
	check.call(run.command("tutorial_next", null, run.revision) and run.phase == Phase.EXPLORATION
		and not run.command("move", TEMPLE, run.revision) and run.maze.current_id == GUARD,
		"Карта відкривається, перехід по діагоналі до Храму відхилено")
	check.call(enter_room(run, STREAM) and run.phase == Phase.EVENT
		and run.current_room().id == "dim_stream" and run.event_choice_ids().size() == 2,
		"Тьмяний Струмок відкриває два штатні варіанти")
	var drink := choice == "drink"
	check.call(run.command("event", choice, run.revision) and run.phase == Phase.EXPLORATION
		and run.stream_result == (Vector2i(2, 1) if drink else Vector2i.ZERO)
		and run.hero.hp == (32 if drink else 30), "Наслідок Струмка застосовано · " + choice)
	if not check.call(enter_room(run, TEMPLE, 5) and run.command("event", "leave", run.revision)
		and not guard_marker(run).has("revisit_due") and run.get_visible_map().lesson_progress.done == 2
		and enter_room(run, WHISPER, 3) and run.battle.enemy.id == "enemy_catacomb_whisper",
		"Храм дає 2/3 без позначки, Шепіт чекає у власній кімнаті"):
		return
	run.finish_roll(run.roll_id)
	var wave_hand := ["defend", "strike", "lunge", "strike", "corruption" if drink else "lunge"]
	check.call(run.battle.intent_slot == 2 and run.phase == Phase.PLAY and run.battle.deck.hand == wave_hand,
		"Рука проти Хвилі має один Захист за обох рішень біля Струмка")
	if block_wave:
		check.call(prepare(run, "defend"), "Єдиний Захист частково поглинає Хвилю")
	var blight_before := run.cards.count("corruption")
	check.call(run.command("end", null, run.revision) and run.showing_blight_hand() and not run.is_complete()
		and run.battle.turn_history.size() == 1 and run.battle.hp > 0,
		"Після одного обміну із Шепотом відкривається показ руки")
	var result := run.battle.turn_history.back() as DungeonBattle.TurnResult
	check.call(result.hero_hp_lost == (4 if block_wave else 9)
		and result.enemy_action_corruption_gained == 1 and run.cards.count("corruption") == blight_before + 1,
		"Хвиля додає справжню Скверну до колоди за обох рішень біля Струмка")
	check.call(run.battle.deck.hand == ["defend", "strike", "lunge", "vow", "corruption"]
		and run.battle.deck.total_cards() == run.cards.size() and not prepare(run, "corruption")
		and not run.command("end", null, run.revision), "Показ руки має п’ять карт і зберігає стан колоди")
	check.call(run.command("tutorial_next", null, run.revision) and not run.is_complete()
		and run.battle.deck.hand.is_empty() and run.battle.turn_history.size() == 1
		and run.battle.deck.total_cards() == run.cards.size() and run.phase == Phase.TUTORIAL_CONTINUE,
		"Після показу руки доступний підсумок Шепоту")
	check.call(run.command("tutorial_next", null, run.revision) and run.phase == Phase.EXPLORATION
		and run.battle == null and guard_marker(run).get("revisit_due", false)
		and run.get_visible_map().lesson_progress.done == 3, "Після Шепоту 3/3 й позначка ?")
	var before := run.cards.duplicate()
	check.call(enter_room(run, GUARD, 2) and run.phase == Phase.EXPLORATION
		and run.maze.room().revisit.stage == "resolved" and run.cards == before
		and not run.finish_room_roll(run.roll_id), "Грань 2 дає одну порожню зустріч")
	check.call(enter_room(run, ENTRANCE) and run.is_complete() and run.battle == null
		and not run.command("end", null, run.revision) and not run.command("tutorial_next", null, run.revision),
		"Навчання завершується біля входу й не приймає додаткових дій")

func guard_marker(run: TutorialRun) -> Dictionary:
	for node: Dictionary in run.get_visible_map().nodes:
		if node.id == GUARD:
			return node
	return {}

func enter_room(run: TutorialRun, id: String, face := 0) -> bool:
	if not run.command("move", id, run.revision):
		return false
	if face == 0:
		return run.phase != Phase.ROOM_REVEAL
	return run.phase == Phase.ROOM_REVEAL and run.maze.reveal_face() == face and run.finish_room_roll(run.roll_id)

func prepare(run: TutorialRun, id: String) -> bool:
	return run.command("card", run.battle.deck.hand.find(id), run.revision)

func at_fork() -> TutorialRun:
	var run := TutorialRun.new()
	if not run.start(71, "hardcore") or not enter_room(run, GUARD, 1):
		return null
	for turn in 3:
		run.finish_roll(run.roll_id)
		if turn == 0 and not run.command("keep", [], run.revision):
			return null
		if not run.command("end", null, run.revision):
			return null
	return run if run.command("tutorial_next", null, run.revision) else null

func verify_reverse_route() -> void:
	var run := at_fork()
	if not check.call(run != null and enter_room(run, WHISPER, 3), "Від розвилки можна одразу до Шепоту"):
		return
	run.finish_roll(run.roll_id)
	check.call(GUIDE.hand_step(run)[0] == "tutorial.wave" and "corruption" not in run.battle.deck.hand,
		"Без Струмка підказка відповідає чистій руці")
	check.call(prepare(run, "defend") and run.command("end", null, run.revision)
		and run.showing_blight_hand() and run.command("tutorial_next", null, run.revision)
		and run.command("tutorial_next", null, run.revision), "Шепіт першим дає урок Скверни")
	check.call(enter_room(run, TEMPLE, 5) and run.command("event", "pray", run.revision)
		and "corruption" not in run.cards, "Храм очищує Скверну Шепоту")
	check.call(enter_room(run, STREAM) and run.command("event", "drink", run.revision)
		and run.cards.count("corruption") == 1 and guard_marker(run).get("revisit_due", false)
		and enter_room(run, GUARD, 2) and enter_room(run, ENTRANCE) and run.is_complete(),
		"Зворотний обхід дає 3/3, повторний кидок та фінал")

func verify_early_return() -> void:
	var run := at_fork()
	if not check.call(run != null and enter_room(run, STREAM) and run.command("event", "drink", run.revision),
		"Початок перевірки раннього повернення"):
		return
	var cards := run.cards.duplicate()
	var hp := run.hero.hp
	var token := run.roll_id
	check.call(enter_room(run, GUARD) and enter_room(run, ENTRANCE) and not run.is_complete()
		and run.get_visible_map().lesson_progress.left == 2 and enter_room(run, GUARD)
		and enter_room(run, STREAM) and run.roll_id == token and run.hero.hp == hp and run.cards == cards,
		"Повернення за 1/3 не дублює лікування, Скверну, кидок чи карти")
	check.call(enter_room(run, TEMPLE, 5) and run.command("event", "pray", run.revision)
		and enter_room(run, WHISPER, 3), "Після повернення можна очиститися до Хвилі")
	run.finish_roll(run.roll_id)
	check.call(GUIDE.hand_step(run)[0] == "tutorial.wave" and run.command("end", null, run.revision)
		and run.command("tutorial_next", null, run.revision) and run.command("tutorial_next", null, run.revision)
		and not guard_marker(run).has("revisit_due") and enter_room(run, GUARD)
		and enter_room(run, ENTRANCE) and run.is_complete(), "Завершення за 3/3 без штучної перевірки")

# Для кожного стану відтворюємо шлях командами гри, потім ідемо за фокусом до виходу.
func verify_all_paths() -> void:
	var paths := [[]]
	var seen := {}
	while not paths.is_empty() and seen.size() <= 51:
		var path: Array = paths.pop_front()
		var run := at_fork()
		for id: String in path:
			if not advance(run, id):
				check.call(false, "Перехід не відтворено · " + str(path))
				return
		var guard: Dictionary = run.maze.level.rooms[GUARD]
		var state := [run.maze.current_id, run.maze.resolved_count - int(guard.last_visit_resolved),
			not guard.revisit.is_empty()]
		for id in [STREAM, TEMPLE, WHISPER]:
			state.append(run.maze.level.rooms[id].resolution)
		if seen.has(state):
			continue
		seen[state] = true
		if run.is_complete():
			continue
		for node: Dictionary in run.get_visible_map().nodes:
			if node.accessible != (node.id in run.maze.links[run.maze.current_id]):
				check.call(false, "Мапа закрила реальний прохід · " + str(path))
				return
			if node.accessible:
				paths.append(path + [node.id])
		for step in 10:
			if run.is_complete() or not advance(run, run.get_visible_map().lesson_focus):
				break
		check.call(run.is_complete(), "Фокус веде до фіналу · " + str(state))
	check.call(seen.size() == 51 and paths.is_empty(), "Перевірено 51 досяжний стан карти")

func advance(run: TutorialRun, id: String) -> bool:
	if not run.command("move", id, run.revision):
		return false
	if run.phase == Phase.ROOM_REVEAL and not run.finish_room_roll(run.roll_id):
		return false
	if run.phase == Phase.EVENT:
		return run.command("event", "leave" if id == TEMPLE else "detour", run.revision)
	if run.phase == Phase.ROLL_INTENT:
		run.finish_roll(run.roll_id)
		return run.command("end", null, run.revision) and run.command("tutorial_next", null, run.revision) \
			and run.command("tutorial_next", null, run.revision)
	return run.phase == Phase.EXPLORATION or run.is_complete()
