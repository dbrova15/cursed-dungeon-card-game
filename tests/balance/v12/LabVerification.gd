extends Node

const Lab := preload("res://tests/balance/v12/LabProfile.gd")
const P := DungeonRun.Phase
const GUARD := "enemy_rotting_guard"
const SLAVE := "enemy_forgotten_slave"
const WHISPER := "enemy_catacomb_whisper"
const ACOLYTE := "enemy_fallen_acolyte"
const PRIEST := "enemy_bone_priest"
const ACTION_DAMAGE := {
	GUARD: [7, 5, 12, 0, 8], "enemy_bone_hound": [14, 10, 10, 0, 7],
	SLAVE: [10, 8, 12, 0, 5], WHISPER: [6, 9, 7, 0, 5],
	ACOLYTE: [8, 6, 11, 0, 5], PRIEST: [16, 7, 14, 0, 10],
}
const ACTION_BLOCK := {
	GUARD: [0, 2, 0, 6, 0], "enemy_bone_hound": [0, 0, 0, 5, 2],
	SLAVE: [0, 0, 0, 6, 0], WHISPER: [0, 0, 0, 6, 3],
	ACOLYTE: [0, 4, 0, 8, 0], PRIEST: [0, 3, 0, 8, 0],
}
var lab: Lab
var checks := 0
var failures := 0

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	lab = Lab.new()
	if setup_profile("E1", 14):
		verify_dice()
		verify_actions()
		verify_defense()
		verify_lunge()
		verify_reactions()
		verify_whisper_and_priest()
	if setup_profile("E2", 14):
		verify_step_back()
	for id in ["E3a", "E3b", "E3c"]:
		if setup_profile(id, 15):
			verify_candidate(id)
	setup_profile("E0", 14)
	print("Лабораторія v12 · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func setup_profile(id: String, rewards: int) -> bool:
	var active := lab.activate(id)
	check(not active.has("error") and active.get("reward_count") == rewards, "Профіль " + id + " · " + str(active))
	if active.has("error"):
		return false
	var expected := 3 if id == "E0" else 5
	check(Registry.enemies_by_id.values().all(func(foe: Dictionary) -> bool: return foe.actions.size() == expected),
		"Кількість дій усіх ворогів · " + id)
	check(int(Registry.get_card("step_back").effects.get("block", 0)) == (3 if id == "E2" else 0)
		and int(Registry.get_card("lunge").effects.damage) == 4
		and int(Registry.get_card("lunge").effects.vs_block) == 4, "Ізоляція Кроку Назад і Випаду · " + id)
	return true

func fixture(enemy: String, slot: int, hand: Array[String] = [], mark := false) -> DungeonRun:
	var run := DungeonRun.new()
	run.observe_metrics = true
	run.start(71, "normal")
	run.route[1] = {"kind":"battle", "id":GUARD}
	if mark:
		run.equipment.append("endurance_mark")
	run.encounter(enemy)
	run.face = slot + 1
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(hand)
	run.command("keep", [], run.revision)
	return run

func advance(run: DungeonRun, slot: int, hand: Array[String]) -> void:
	run.face = slot + 1
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(hand)

func exchange(run: DungeonRun, sequence: Array[String]) -> DungeonBattle.TurnResult:
	var battle := run.battle
	var card_ids := battle.deck.hand.duplicate()
	var positions: Array[int] = []
	for id in sequence:
		var index := card_ids.find(id)
		positions.append(index)
		card_ids[index] = ""
	var initial := {"rng": run.rng.state, "hand": battle.deck.hand.duplicate(), "energy": run.hero.energy}
	var forecast := BattlePreview.calculate(battle, positions)
	check(not forecast.is_empty() and run.rng.state == initial.rng and battle.deck.hand == initial.hand
		and run.hero.energy == initial.energy, "Прогноз зберігає стан · " + str(sequence))
	for id in sequence:
		check(run.command("card", battle.deck.hand.find(id), run.revision), "Підготовка дозволена · " + id)
	check(run.command("end", null, run.revision), "Рівно одне підтвердження обміну")
	var result := battle.turn_history.back() as DungeonBattle.TurnResult
	var predicted := forecast.result as DungeonBattle.TurnResult
	check(result.hero_hp_lost == predicted.hero_hp_lost and result.enemy_hp_lost == predicted.enemy_hp_lost
		and result.enemy_block_removed == predicted.enemy_block_removed
		and result.corruption_gained == predicted.corruption_gained and result.hero_block_carried == predicted.hero_block_carried,
		"Прогноз збігається з обміном · %s · %d · %s" % [battle.enemy.id, result.intent_slot, sequence])
	return result

func verify_dice() -> void:
	var run := fixture(GUARD, 0)
	var free := [0, 0, 0, 0, 0]
	var capped := [0, 0, 0, 0, 0]
	var valid := true
	for index in 20000:
		run.intent_streak = 0
		run.roll_intent()
		valid = valid and run.face in [1, 2, 3, 4, 5]
		free[run.face - 1] += 1
		run.intent_streak = 2
		run.last_intent_action = 3
		run.roll_intent()
		valid = valid and run.face in [1, 2, 3, 5]
		capped[run.face - 1] += 1
	check(valid and free.all(func(n: int) -> bool: return absi(n - 4000) < 300)
		and capped[3] == 0 and ([0, 1, 2, 4] as Array).all(func(i: int) -> bool: return absi(capped[i] - 5000) < 320),
		"Рівномірність d6 · 20 000 без ліміту й 20 000 з лімітом · %s / %s" % [free, capped])
	for illegal in [6, 4]:
		run.face = illegal
		var revision := run.revision
		run.finish_roll(run.roll_id)
		check(run.revision == revision and run.phase == P.ROLL_INTENT, "Не оголошено недопустиму грань %d" % illegal)
	run.encounter(GUARD)
	check(run.intent_streak == 0 and run.last_intent_action == -1, "Лічильник повторів скидається на початку бою")

func verify_actions() -> void:
	for id: String in ACTION_DAMAGE:
		for slot in 5:
			var run := fixture(id, slot)
			var result := exchange(run, [])
			check(result.intent_slot == slot and result.hero_hp_lost == ACTION_DAMAGE[id][slot]
				and result.enemy_block_gained == ACTION_BLOCK[id][slot] and run.battle.turn_history.size() == 1,
				"Одна відповідь %s · %s" % [id, ["A", "B", "C", "D", "E"][slot]])

func verify_defense() -> void:
	var run := fixture(GUARD, 3, ["strike", "guarded_step"], true)
	run.battle.block = 2
	var first := exchange(run, ["strike", "guarded_step"])
	check(first.hero_hp_lost == 0 and first.enemy_hp_lost == 4 and first.enemy_block_gained == 6
		and first.hero_block_carried == 3 and run.battle.first_hit_reduction == 2
		and EnemyIntent.damage_text(run.battle.intent) == "0", "Чиста оборона, відкладений блок, Клятва і Знак")
	advance(run, 0, ["defend"])
	var next := exchange(run, ["defend"])
	check(next.hero_hp_lost == 0 and next.hero_block_used == 5 and run.battle.first_hit_reduction == 0,
		"Перший повністю заблокований удар витрачає Знак")

func verify_lunge() -> void:
	for block in [0, 1, 6, 8]:
		var run := fixture(GUARD, 3, ["lunge"])
		run.battle.block = block
		var hit: Dictionary = exchange(run, ["lunge"]).attacks[0]
		check(hit.damage == (4 if block == 0 else 8), "Випад 4/8 проти блоку %d" % block)
	var chained := fixture(GUARD, 3, ["strike", "lunge"])
	chained.battle.block = 6
	check(exchange(chained, ["strike", "lunge"]).attacks[1].damage == 4, "Випад після повного вичерпання блоку")

func verify_reactions() -> void:
	for probe: Array in [[0, 5], [5, 0], [6, 3], [9, 0]]:
		var run := fixture(SLAVE, 4)
		run.hero.block = probe[0]
		check(exchange(run, []).hero_hp_lost == probe[1], "Караючий удар проти блоку %d" % probe[0])
	var row := fixture(SLAVE, 4, ["guarded_step"])
	check(exchange(row, ["guarded_step"]).hero_hp_lost == 3, "Раб E враховує підготовлений блок")
	var breach := fixture(SLAVE, 2)
	breach.hero.block = 10
	check(exchange(breach, []).hero_hp_lost == 4, "Пролом C зберігає окремий розрахунок")
	for probe: Array in [[[], 5], [["strike"], 10]]:
		var hand: Array[String] = []
		hand.assign(probe[0])
		var run := fixture(ACOLYTE, 4, hand)
		check(exchange(run, hand).hero_hp_lost == probe[1], "Відплата поточного ряду · " + str(hand))
	var previous := fixture(ACOLYTE, 3)
	exchange(previous, [])
	advance(previous, 0, ["strike"])
	check(exchange(previous, ["strike"]).hero_hp_lost == 10, "A Послушника реагує на попередній хід")

func verify_whisper_and_priest() -> void:
	var whisper := fixture(WHISPER, 3)
	exchange(whisper, [])
	check(whisper.battle.ignore_corruption, "Оборона Шепоту зберігає пасив")
	advance(whisper, 2, ["empowered_defend"])
	var blocked := exchange(whisper, ["empowered_defend"])
	check(blocked.corruption_gained == 0 and whisper.battle.ignore_corruption, "Повністю заблокована C зберігає пасив")
	advance(whisper, 4, ["guarded_step"])
	var first := exchange(whisper, ["guarded_step"])
	check(first.hero_hp_lost == 0 and first.enemy_block_gained == 3 and first.corruption_ignored
		and first.corruption_gained == 0, "Першу Скверну E проігноровано навіть при повному блоці")
	advance(whisper, 4, ["guarded_step"])
	check(exchange(whisper, ["guarded_step"]).corruption_gained == 1, "Наступна E додає рівно одну Скверну")

	var priest := fixture(PRIEST, 4, ["strike"])
	priest.battle.hp = 1
	var phase_one := exchange(priest, ["strike"])
	check(phase_one.seal_broken and phase_one.hero_hp_lost == 10 and phase_one.corruption_gained == 1
		and priest.battle.intent.hit_damage == [5, 5], "Оголошена E зберігає 2×5 після переходу")
	advance(priest, 4, ["strike"])
	priest.hero.hp = 12
	var phase_two := exchange(priest, ["strike"])
	check(phase_two.hero_hp_lost == 12 and phase_two.corruption_gained == 0 and priest.phase == P.LOST
		and phase_two.metrics.enemy_hp_after == 0, "E фази II дає 2×6 без Скверни, одночасна загибель є поразкою")
	var wrath := fixture(PRIEST, 2, ["strike"])
	wrath.battle.hp = 1
	var transition := exchange(wrath, ["strike"])
	check(transition.hero_hp_lost == 14 and transition.corruption_gained == 1, "C під час переходу зберігає базовий ефект")
	advance(wrath, 2, ["defend"])
	check(exchange(wrath, ["defend"]).corruption_gained == 1, "C у фазі II додає Скверну після виживання")

func verify_step_back() -> void:
	var run := fixture(GUARD, 3, ["step_back", "dark_resolve"])
	var result := exchange(run, ["step_back", "dark_resolve"])
	check(result.card_effects[0].block == 3 and result.card_effects[0].draw == 2 and result.card_effects[1].draw == 0,
		"Крок Назад має 3 блоки й добір із сумарним лімітом +2")
	run.face = 1
	run.finish_roll(run.roll_id)
	check(run.battle.deck.hand.size() == 7 and run.battle.turn_start.bonus_drawn == 2, "Фактично отримано дві додаткові карти")
	var terminal := fixture(GUARD, 3, ["step_back", "strike"])
	terminal.battle.hp = 1
	var battle := terminal.battle
	exchange(terminal, ["step_back", "strike"])
	check(terminal.phase == P.REWARD and battle.next_draw == 0, "Бонус добору згасає після перемоги")

func verify_candidate(profile: String) -> void:
	var id: String = {"E3a": "lab_counterstrike", "E3b": "lab_decisive_charge", "E3c": "lab_break_stance"}[profile]
	var run := fixture(ACOLYTE, 4, ["guarded_step", "restrained_step", "vow", id])
	run.hero.energy = 5
	run.battle.block = 5
	var result := exchange(run, ["guarded_step", "restrained_step", "vow", id])
	var attack: Dictionary = result.attacks[0]
	var hit: int = {"E3a": 7, "E3b": 16, "E3c": 6}[profile]
	var extra_block: int = {"E3a": 3, "E3b": 2, "E3c": 0}[profile]
	var removed := 4 if profile == "E3c" else 0
	check(attack.damage == hit and attack.empower == 3 and result.card_effects.back().block == extra_block
		and result.card_effects.back().energy == (2 if profile == "E3b" else 1),
		"Обітниця, вартість і блок · " + profile)
	check(result.metrics.raw_incoming == 10 and result.step_energy == 0 and run.battle.next_draw == 0,
		"Відплата й скасування обох бонусів за відсутність атак · " + profile)
	check(result.enemy_block_removed == removed and result.enemy_block_used == 5 - removed
		and result.enemy_hp_lost == hit - (5 - removed), "Розділено зняття, поглинання та втрату HP · " + profile)
	var prize := Registry.get_reward(id)
	check(prize.tier == "CORE" and prize.type == "active" and prize.effects.card == id
		and id in run.rules.rewards and run.reward_available(id), "Доступна саме CORE-нагорода кандидата · " + profile)
	run.phase = P.REWARD
	run.reward_ids.assign([id])
	check(run.command("reward", id, run.revision) and id in run.cards, "Нагорода додає карту до колоди · " + profile)
	run.battle.deck.draw_pile.assign([id])
	run.finish_roll(run.roll_id)
	check(id in run.battle.deck.hand, "Карту можна добрати в наступному бою · " + profile)
	if profile == "E3c":
		for block in [0, 1, 4, 6, 8]:
			var single := fixture(GUARD, 3, [id, "lunge"])
			single.battle.block = block
			var rr := exchange(single, [id, "lunge"])
			check(rr.enemy_block_removed == mini(4, block) and rr.attacks[0].damage == 3
				and rr.attacks[1].damage == (8 if block > 7 else 4), "Зрив Стійки перед Випадом · блок %d" % block)
