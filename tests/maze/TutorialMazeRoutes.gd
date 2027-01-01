extends RefCounted

const Scenario := preload("res://game/run/TutorialMazeScenario.gd")
const TutorialGuide := preload("res://game/ui/TutorialGuide.gd")
const Phase := DungeonRun.Phase
const GUARD := "r_1_0"
const FIRST_EVENT_ROOM := "r_2_0"
const ENTRANCE := "r_0_0"
const SECOND_EVENT_ROOM := "r_2_1"
const WHISPER := "r_1_1"

var check: Callable

func _init(assertion: Callable) -> void:
	check = assertion

func verify() -> void:
	verify_scenario()
	verify_guard()
	verify_fallback_turn()
	verify_whisper_opening()
	verify_retry()
	verify_route(false, false)
	verify_route(true, false)
	verify_route(false, true)

func verify_scenario() -> void:
	var dungeon := Registry.get_dungeon("cursed_dungeon")
	var archetype := Registry.get_player_archetype(CharacterCatalog.DEFAULT_ID)
	var deck := DeckFactory.create_starting_deck(Registry, archetype.starting_deck, false)
	var lessons := Scenario.load_lessons(dungeon, deck.draw_pile)
	var layout := Registry.read_object(Scenario.MAP_PATH)
	check.call(not Scenario.build_map(layout, dungeon.maze, lessons).is_empty(), "Навчальна карта валідна")
	var invalid := layout.duplicate(true)
	invalid.steps[1].cell = [3, 0]
	check.call(Scenario.build_map(invalid, dungeon.maze, lessons).is_empty(), "Несуміжний прохід відхилено")
	invalid = layout.duplicate(true)
	invalid.steps[1].face = 6
	invalid.steps[2].face = 5
	check.call(Scenario.build_map(invalid, dungeon.maze, lessons).is_empty(), "Грані подій звіряються з їхніми типами")
	invalid = layout.duplicate(true)
	invalid.steps[-1].face = 6
	check.call(Scenario.build_map(invalid, dungeon.maze, lessons).is_empty(), "Несумісний повторний кидок відхилено")
	var diary: Dictionary = lessons.get(TutorialRun.Lessons.DIARY, {}).duplicate(true)
	check.call(Scenario.valid_rewards(diary, dungeon), "Щоденник має штатні нагороди для навчання")
	diary.rewards = ["blade", "purified_vow", "rest"]
	check.call(not Scenario.valid_rewards(diary, dungeon), "Щоденник не пропонує вилучення навчальної карти")
	var guard: Dictionary = lessons.get(Scenario.GUARD_LESSON, {}).duplicate(true)
	if not check.call(not guard.is_empty(), "Дані Сторожа завантажено"):
		return
	for bad_hp in [0, 29, 18.5, "18"]:
		guard.start_hp = bad_hp
		check.call(not Scenario.valid_turns(guard, deck.draw_pile, dungeon), "Некоректне початкове здоров’я відхилено")

func verify_guard() -> void:
	var run := TutorialRun.new()
	if not check.call(run.start(71) and enter_room(run, GUARD, 1), "Сторож у першій кімнаті"):
		return
	check.call(run.battle.hp == 18 and run.battle.enemy.hp == 28, "Сторож починає з 18/28 здоров’я")
	run.finish_roll(run.roll_id - 1)
	check.call(run.phase == Phase.ROLL_INTENT and run.battle.deck.hand.is_empty(), "Старий кидок не роздає карти")
	run.finish_roll(run.roll_id)
	check.call(run.phase == Phase.PLAY and not run.command("keep", [], run.revision)
		and run.battle.deck.hand == ["defend", "strike", "defend", "strike", "defend"], "Сторож починається без заміни карт")
	check.call(play_turn(run, ["defend", "strike", "strike"]) and run.battle.hp == 6 and run.hero.hp == 30,
		"Захист і два Удари залишають Сторожу 6 здоров’я")
	check.call(run.face == 4 and run.phase == Phase.ROLL_INTENT, "Другий кидок дає Бойову стійку")
	run.finish_roll(run.roll_id)
	check.call(play_turn(run, ["vow", "strike", "strike"]) and run.phase == Phase.REWARD and run.battle.hp == 0,
		"Обітниця та Удари відкривають нагороду на другому ході")
	check.call(run.reward_ids == ["lab_interrupting_strike", "blade", "empowered_defend"],
		"Перемога над Сторожем відкриває задані нагороди")

func verify_fallback_turn() -> void:
	var run := TutorialRun.new()
	if not check.call(run.start(71) and enter_room(run, GUARD, 1), "Запуск довгого бою"):
		return
	for turn in 4:
		run.finish_roll(run.roll_id)
		if not check.call(play_turn(run, ["defend", "defend"]) and run.phase == Phase.ROLL_INTENT,
			"Попередній захисний хід не перериває бій · %d" % (turn + 1)):
			return
	var face := run.face
	run.finish_roll(run.roll_id)
	check.call(run.phase == Phase.PLAY and run.battle.round_number == 5
		and face >= 1 and face <= 5 and face != 1 and run.battle.deck.hand.size() == 5
		and run.battle.deck.total_cards() == run.cards.size() and not run.guided_turn(),
		"П’ятий хід використовує звичайні добір, кидок та обмеження повторів")

func verify_whisper_opening() -> void:
	for read_diary_first in [false, true]:
		for mask in 32:
			var run := at_fork()
			var ready: bool = run != null and (not read_diary_first
				or (enter_room(run, FIRST_EVENT_ROOM, 5) and read_diary(run) and confirm_offering(run, SECOND_EVENT_ROOM)))
			ready = ready and enter_room(run, WHISPER, 3)
			if not check.call(ready, "Шепіт доступний з будь-якого боку"):
				return
			run.finish_roll(run.roll_id)
			if not check.call(run.phase == Phase.MULLIGAN and run.battle.hp == 19 and run.battle.enemy.hp == 25,
				"Шепіт має 19/25 і пропонує заміну"):
				return
			var original := run.battle.deck.hand.duplicate()
			check.call((RunChoices.CORRUPTION in original) == read_diary_first,
				"Початкова рука Шепоту містить Скверну лише після читання Щоденника")
			var replacements := ["strike", "lunge", "strike", "vow", "defend"]
			var selected: Array[int] = []
			var kept: Array[String] = []
			for index in 5:
				if mask & (1 << index):
					selected.append(index)
				else:
					kept.append(original[index])
			if not check.call(run.command("keep", selected, run.revision) and run.battle.deck.hand == kept + replacements.slice(0, selected.size()),
				"Заміна відкриває авторські карти у визначеному порядку"):
				return
			check.call(max_damage(run.battle.deck.hand, run.hero.energy) < run.battle.hp
				and run.hero.energy == run.hero.energy_max, "Усі легальні комбінації лишають Шепіт живим")
			verify_wave_after_mulligan(run)

func verify_wave_after_mulligan(run: TutorialRun) -> void:
	var defense: Array[String] = run.battle.deck.hand.filter(func(id: String) -> bool:
		return Registry.get_card(id).effects.get("block", 0) > 0)
	var blight_before := run.cards.count(RunChoices.CORRUPTION)
	if not check.call(defense.count("defend") <= 1 and play_turn(run, defense),
		"Усі карти з блоком можна зіграти разом, у руці максимум один Захист"):
		return
	var result: DungeonBattle.TurnResult = run.battle.turn_history.back()
	check.call(result.hero_block_used <= 8 and result.hero_hp_lost > 0 and result.continues
		and result.enemy_action_corruption_gained == 1 and run.cards.count(RunChoices.CORRUPTION) == blight_before + 1,
		"Навіть найбільший блок після заміни пропускає Хвилю та додає одну Скверну")

func verify_retry() -> void:
	var guard := TutorialRun.new()
	if not check.call(guard.start(71), "Навчання відкривається для повторної спроби"):
		return
	guard.hero.hp = 2
	if not check.call(enter_room(guard, GUARD, 1), "Сторож доступний з низьким здоров’ям"):
		return
	guard.finish_roll(guard.roll_id)
	verify_loss(guard, 2, 0)
	var whisper := at_fork()
	if not check.call(whisper != null and visit_events_from_guard(whisper), "Обидві події завершено до Шепоту"):
		return
	whisper.modifiers = {"energy_first": 1, "energy_second": 1}
	whisper.hero.hp = 3
	if not check.call(enter_room(whisper, WHISPER, 3), "Шепіт доступний з низьким здоров’ям"):
		return
	whisper.finish_roll(whisper.roll_id)
	check.call(whisper.command("keep", [], whisper.revision), "Рука Шепоту підтверджена")
	verify_loss(whisper, 3, 5)
	whisper.finish_roll(whisper.roll_id)
	check.call(whisper.hero.energy == 4 and whisper.battle.event_energy(2) == 1,
		"Повтор Шепоту зберігає тестовий бонус енергії в обох ходах")
	if not check.call(whisper.command("keep", [1], whisper.revision)
		and whisper.command("card", whisper.battle.deck.hand.find("defend"), whisper.revision)
		and TutorialGuide.hand_step(whisper) == PackedStringArray(["tutorial.wave_vow", "vow"]),
		"Після Захисту підказка вказує на Обітницю, якщо прогноз іще смертельний"):
		return
	if not check.call(play_turn(whisper, ["vow"]) and whisper.hero.hp == 2
		and whisper.battle.turn_history.back().enemy_action_corruption_gained == 1,
		"Захист і Обітниця дають пережити Хвилю з трьома HP й отримати Скверну"):
		return
	whisper.finish_roll(whisper.roll_id)
	whisper.battle.create_statuses()
	whisper.battle.statuses.apply(DungeonBattle.Statuses.FLESH_ROT, "test")
	whisper.battle.statuses.begin_exchange()
	whisper.hero.hp = 1
	check.call(play_turn(whisper, []) and whisper.loss_result != null and whisper.loss_result.periodic_hero_hp == 1
		and whisper.loss_result.hero_hp_lost == 1 and whisper.loss_result.hero_block_used == 0,
		"Смертельне Гниття відрізняється в результаті від удару ворога")

func verify_loss(run: TutorialRun, hp: int, blocked: int) -> void:
	var start_cards := run.cards.duplicate()
	var attempt: int = run.maze.interaction().attempt
	var hand: Array = ["defend"] if blocked > 0 else []
	if not check.call(play_turn(run, hand) and run.phase == Phase.TUTORIAL_CONTINUE and run.loss_result != null,
		"Поразка відкриває пояснення результату останнього ходу"):
		return
	check.call(run.loss_result.hero_hp_lost == hp and run.loss_result.hero_block_used == blocked,
		"Пояснення отримує фактичні втрати здоров’я й блок")
	check.call(not run.command("tutorial_retry", null, run.revision - 1)
		and run.command("tutorial_retry", null, run.revision)
		and run.phase == Phase.ROLL_INTENT and run.hero.hp == hp and run.cards == start_cards
		and run.maze.interaction().attempt == attempt + 1, "Повтор відновлює знімок один раз")

func max_damage(hand: Array[String], energy: int, empower := 0) -> int:
	var best := 0
	for index in hand.size():
		var id := hand[index]
		if id == RunChoices.CORRUPTION:
			continue
		var card := Registry.get_card(id)
		if card.cost > energy:
			continue
		var rest := hand.duplicate()
		rest.remove_at(index)
		var damage := int(card.effects.get("damage", 0))
		var next_empower := int(card.effects.get("empower", 0)) + (empower if damage == 0 else 0)
		best = maxi(best, damage + (empower if damage > 0 else 0) + max_damage(rest, energy - int(card.cost), next_empower))
	return best

func verify_route(reverse: bool, early: bool) -> void:
	var run := at_fork()
	if not check.call(run != null and not run.command("move", SECOND_EVENT_ROOM, run.revision),
		"Сусідні проходи доступні, діагональний перехід відхилено"):
		return
	if reverse:
		if not check.call(win_whisper(run) and enter_room(run, SECOND_EVENT_ROOM, 5)
			and read_diary(run) and confirm_offering(run, FIRST_EVENT_ROOM),
			"Шлях через Шепіт зберігає звичайну подію першою"):
			return
	else:
		if not check.call(enter_room(run, FIRST_EVENT_ROOM, 5) and diary_choices_available(run)
			and RunChoices.CORRUPTION not in run.cards, "Обидві дії Щоденника доступні без Скверни"):
			return
		var cards_before := run.cards.duplicate()
		if not check.call(run.command("event", "leave", run.revision) and run.cards == cards_before
			and run.phase == Phase.EXPLORATION, "Пропуск Щоденника завершує кімнату без наслідків"):
			return
		if early:
			var cards := run.cards.duplicate()
			var token := run.roll_id
			check.call(enter_room(run, GUARD) and enter_room(run, ENTRANCE) and not run.is_complete()
				and enter_room(run, GUARD) and enter_room(run, FIRST_EVENT_ROOM)
				and run.roll_id == token and run.cards == cards,
				"Раннє повернення не повторює кидок чи звичайну подію")
		if not check.call(confirm_offering(run, SECOND_EVENT_ROOM) and RunChoices.CORRUPTION not in run.cards
			and not guard_marker(run).get("revisit_due", false) and win_whisper(run),
			"Огляд підношення дозволяє почати бій із Шепотом без Скверни"):
			return
	check.call(run.get_visible_map().lesson_progress.done == 3
		and guard_marker(run).get("revisit_due", false) != early, "3/3, відлік знака ? залежить від останнього візиту")
	check.call(enter_room(run, GUARD, 0 if early else 2)
		and enter_room(run, ENTRANCE) and run.is_complete(), "Вхід відкриває фінал")

func diary_choices_available(run: TutorialRun) -> bool:
	if run.current_room().id != TutorialRun.Lessons.DIARY:
		return false
	var diary := Registry.get_event(run.current_room().id)
	var choices := run.event_choice_ids()
	return choices.size() == 2 and "read" in choices and "leave" in choices \
		and RunChoices.unavailable(diary.choices.read.effects, run.hero, run.cards, run.profile).is_empty() \
		and RunChoices.unavailable(diary.choices.leave.effects, run.hero, run.cards, run.profile).is_empty()

func read_diary(run: TutorialRun) -> bool:
	if not check.call(diary_choices_available(run), "Щоденник пропонує прочитати або залишити"):
		return false
	var diary := Registry.get_event(run.current_room().id)
	var corruption_before := run.cards.count(RunChoices.CORRUPTION)
	var added := RunChoices.corruption(diary.choices.read.effects, run.difficulty)
	return check.call(run.command("event", "read", run.revision)
		and run.cards.count(RunChoices.CORRUPTION) == corruption_before + added
		and run.phase == Phase.REWARD and run.reward_source == "diary"
		and run.reward_ids == ["blade", "empowered_defend", "rest"],
		"Читання застосовує Скверну й відкриває три навчальні нагороди") and claim_reward(run)

func visit_events_from_guard(run: TutorialRun) -> bool:
	return enter_room(run, FIRST_EVENT_ROOM, 5) and run.command("event", "leave", run.revision) \
		and confirm_offering(run, SECOND_EVENT_ROOM)

func confirm_offering(run: TutorialRun, room_id: String) -> bool:
	var id := TutorialRun.Lessons.OFFERING
	if not enter_room(run, room_id, 6) or not run.needs_forced_event_confirmation() or run.current_room().id != id:
		return false
	var preview := run.forced_event_preview(Registry.get_event(id))
	var cards_before := run.cards.duplicate()
	var modifiers_before := run.modifiers.duplicate(true)
	var hp_before := run.hero.hp
	return preview.choice_id == "inspect" and preview.values.corruption == 0 \
		and not run.command("event", "leave", run.revision) and run.command("confirm_event", null, run.revision) \
		and run.phase == Phase.EXPLORATION and run.cards == cards_before \
		and run.hero.hp == hp_before and run.modifiers == modifiers_before

func win_whisper(run: TutorialRun) -> bool:
	if not enter_room(run, WHISPER, 3):
		return false
	run.finish_roll(run.roll_id)
	if not run.command("keep", [], run.revision) or not play_turn(run, ["defend", "strike", "lunge"]):
		return false
	run.finish_roll(run.roll_id)
	return play_turn(run, ["strike", "strike"]) and claim_reward(run)

func at_fork(run: TutorialRun = null) -> TutorialRun:
	if run == null:
		run = TutorialRun.new()
		if not run.start(71):
			return null
	if not enter_room(run, GUARD, 1):
		return null
	run.finish_roll(run.roll_id)
	if not play_turn(run, ["defend", "strike", "strike"]):
		return null
	run.finish_roll(run.roll_id)
	if not play_turn(run, ["vow", "strike", "strike"]) or not claim_reward(run):
		return null
	return run

func claim_reward(run: TutorialRun) -> bool:
	return run.phase == Phase.REWARD and not run.reward_ids.is_empty() \
		and run.command("reward", run.reward_ids[0], run.revision)

func play_turn(run: TutorialRun, ids: Array) -> bool:
	for id: String in ids:
		if not run.command("card", run.battle.deck.hand.find(id), run.revision):
			return false
	return run.command("end", null, run.revision)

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
