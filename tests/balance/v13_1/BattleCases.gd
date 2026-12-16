extends RefCounted

const S := preload("res://game/battle/BattleStatuses.gd")
const GUARD := "enemy_rotting_guard"
const SLAVE := "enemy_forgotten_slave"
const WHISPER := "enemy_catacomb_whisper"
const ACOLYTE := "enemy_fallen_acolyte"
const PRIEST := "enemy_bone_priest"
const CUT := "lab_deep_cut"
const INTERRUPT := "lab_interrupting_strike"
const BREAK := "lab_break_stance"

static func baseline(qa) -> void:
	var run: DungeonRun = qa.fixture_case(SLAVE, 4, ["defend", "defend"])
	qa.exchange_case(run, ["defend", "defend"])
	qa.check(run.battle.statuses.next_count(S.BONE_WEAKNESS) == 2, "B0 зберігає неміч через повний блок")
	qa.check(not Registry.get_card(INTERRUPT).effects.has("block") and int(Registry.get_card("lunge").effects.damage) == 4,
		"B0 зберігає старий Випад і Переривальний Удар")

static func run(qa, interrupt_damage := 4, interrupt_block := 2) -> void:
	lunge(qa)
	new_block(qa)
	interrupt(qa, interrupt_damage, interrupt_block)
	enemy_conditions(qa)
	ticks(qa)
	tick_terminals(qa)

static func lunge(qa) -> void:
	for prior in [0, 1, 6]:
		var run: DungeonRun = qa.fixture_case(GUARD, 3, ["lunge"])
		run.battle.block = prior
		var result: DungeonBattle.TurnResult = qa.exchange_case(run, ["lunge"])
		qa.check(result.attacks[0].damage == (5 if prior == 0 else 8), "Випад 5/8 · старий блок %d" % prior)
	var run: DungeonRun = qa.fixture_case(GUARD, 3, ["strike", "vow", "lunge"])
	run.battle.block = 6
	qa.seed_status(run.battle, S.MUSCLE_DECAY)
	qa.seed_status(run.battle, S.BREACHED_DEFENSE)
	var measured: DungeonBattle.TurnResult = qa.exchange_case(run, ["strike", "vow", "lunge"])
	qa.check(measured.attacks[1].damage == 8 and measured.attacks[1].vs_block == 0 and measured.attacks[1].empower == 3,
		"Випад бачить старий блок після попереднього удару і складає модифікатори")

static func new_block(qa) -> void:
	for example: Array in [[2,1],[3,2],[4,2],[5,3],[6,3],[8,4]]:
		var run: DungeonRun = qa.fixture_case(GUARD, 3, [BREAK])
		run.battle.block = 6
		run.battle.intent.block = example[0]
		var result: DungeonBattle.TurnResult = qa.exchange_case(run, [BREAK])
		qa.check(result.enemy_hp_lost == 0 and result.enemy_block_used == 4 and result.enemy_block_removed == 0
			and result.enemy_block_gained == example[1], "Половина тільки нового блоку · " + str(example))
	var span: DungeonRun = qa.fixture_case(GUARD, 3, [BREAK])
	qa.seed_status(span.battle, S.BONE_WEAKNESS)
	qa.exchange_case(span, [BREAK])
	qa.advance_case(span, 1, ["defend"])
	var active: DungeonBattle.TurnResult = qa.exchange_case(span, ["defend"])
	qa.check(active.enemy_block_gained == 1 and active.card_effects[0].block == 4, "Другий обмін і незмінний множник Немочі")
	qa.advance_case(span, 3, [])
	var expired: DungeonBattle.TurnResult = qa.exchange_case(span, [])
	qa.check(expired.enemy_block_gained == 6, "Порушення стійки не діє в T+2")

static func interrupt(qa, damage: int, block: int) -> void:
	var run: DungeonRun = qa.fixture_case(GUARD, 3, [INTERRUPT])
	qa.seed_status(run.battle, S.BONE_WEAKNESS)
	var none: DungeonBattle.TurnResult = qa.exchange_case(run, [INTERRUPT])
	qa.check(none.attacks[0].damage == damage and none.card_effects[0].block == block
		and none.hero_block_carried == block and not none.card_effects[0].disrupted,
		"Зрив без цілі застосовує тільки базові ефекти карти")
	qa.advance_case(run, 2, [INTERRUPT])
	var disrupted: DungeonBattle.TurnResult = qa.exchange_case(run, [INTERRUPT])
	qa.check(disrupted.enemy_hp_lost == 0 and disrupted.card_effects[0].disrupted
		and disrupted.hero_hp_lost == 12 - 2 * block and disrupted.response.hit_damage == [12],
		"Старий блок поглинає атаку, C відповідає без підготовки")
	var again: DungeonRun = qa.fixture_case(GUARD, 3, [])
	qa.exchange_case(again, [])
	qa.advance_case(again, 3, [INTERRUPT])
	var recreated: DungeonBattle.TurnResult = qa.exchange_case(again, [INTERRUPT])
	qa.check(recreated.card_effects[0].disrupted and again.battle.prepared_bonus().damage == 4, "D створює нову підготовку після зриву")
	var priest: DungeonRun = qa.fixture_case(PRIEST, 2, ["vow", INTERRUPT, "guarded_step"])
	priest.battle.hp = 6
	var final: DungeonBattle.TurnResult = qa.exchange_case(priest, ["vow", INTERRUPT, "guarded_step"])
	qa.check(final.seal_broken and final.attacks[0].damage == damage + 3 and final.step_energy == 0 and final.corruption_gained == 1
		and final.response.damage == 14, "Обітниця, умова без атаки та фіксована фаза Жерця")

static func enemy_conditions(qa) -> void:
	for hp in [1, 20]:
		var run: DungeonRun = qa.fixture_case(SLAVE, 4, ["defend"])
		run.hero.hp = hp
		var result: DungeonBattle.TurnResult = qa.exchange_case(run, ["defend"])
		var event := result.status_events[0]
		qa.check(event.id == S.BONE_WEAKNESS and event.failure == ("hero_dead" if hp == 1 else ""),
			"Неміч після одного фактичного HP, умова виживання")
		if hp > 1:
			for i in 3:
				qa.advance_case(run, [3, 1, 3][i], ["defend"])
				var turn: DungeonBattle.TurnResult = qa.exchange_case(run, ["defend"])
				qa.check(turn.card_effects[0].block == (4 if i < 2 else 5), "Тривалість немочі")
	var shield: DungeonRun = qa.fixture_case(SLAVE, 4, ["guarded_step"])
	var stopped: DungeonBattle.TurnResult = qa.exchange_case(shield, ["guarded_step"])
	qa.check(stopped.status_events[0].failure == "no_hp_loss", "Повний блок відвертає неміч")
	var acolyte: DungeonRun = qa.fixture_case(ACOLYTE, 4, ["guarded_step", "defend"])
	var first: DungeonBattle.TurnResult = qa.exchange_case(acolyte, ["guarded_step", "defend"])
	qa.check(first.response.damage == 7 and first.hero_hp_lost == 0 and acolyte.battle.statuses.next_count(S.MUSCLE_DECAY) == 2,
		"Проклятий обіт 7 і Тління навіть через блок")
	qa.advance_case(acolyte, 4, [])
	var second: DungeonBattle.TurnResult = qa.exchange_case(acolyte, [])
	qa.check(second.response.damage == 7, "Дія E не успадковує бонус попередньої бездіяльності")

static func ticks(qa) -> void:
	var run: DungeonRun = qa.fixture_case(WHISPER, 4, ["defend", CUT])
	var first: DungeonBattle.TurnResult = qa.exchange_case(run, ["defend", CUT])
	qa.check(first.periodic_hero_hp == 0 and first.periodic_enemy_hp == 0, "У T тика немає")
	for i in 3:
		qa.advance_case(run, [3, 1, 3][i], ["guarded_step"])
		var turn: DungeonBattle.TurnResult = qa.exchange_case(run, ["guarded_step"])
		var actual := 3 if i < 2 else 0
		qa.check(turn.periodic_hero_hp == actual and turn.periodic_enemy_hp == actual, "Обидва стани · обмін %d" % (i + 2))
	var pair: DungeonRun = qa.fixture_case(WHISPER, 4, [CUT])
	qa.exchange_case(pair, [CUT])
	qa.advance_case(pair, 4, [CUT])
	var refresh: DungeonBattle.TurnResult = qa.exchange_case(pair, [CUT])
	qa.check(refresh.periodic_hero_hp == 3 and refresh.periodic_enemy_hp == 3 and pair.battle.statuses.next_count(S.LACERATION) == 2,
		"Повторне накладання обох ефектів зберігає належний тик")
	var ritual: DungeonRun = qa.fixture_case(PRIEST, 3, [])
	qa.exchange_case(ritual, [])
	qa.check(ritual.battle.statuses == null, "Темний ритуал лише готується")
	qa.advance_case(ritual, 4, ["defend", "defend"])
	var response: DungeonBattle.TurnResult = qa.exchange_case(ritual, ["defend", "defend"])
	qa.check(response.hero_hp_lost == 0 and ritual.battle.statuses.next_count(S.FLESH_ROT) == 2
		and ritual.battle.statuses.tick_damage(S.FLESH_ROT) == 3, "Ритуал накладає те саме Гниття через повний блок")

static func tick_terminals(qa) -> void:
	var death: DungeonRun = qa.fixture_case(GUARD, 3)
	death.hero.hp = 3
	death.hero.block = 9
	death.battle.hp = 3
	qa.seed_status(death.battle, S.FLESH_ROT)
	qa.seed_status(death.battle, S.LACERATION)
	var tied: DungeonBattle.TurnResult = qa.exchange_case(death, [])
	qa.check(tied.periodic_enemy_hp == 3 and tied.periodic_hero_hp == 3 and death.phase == DungeonRun.Phase.LOST
		and tied.hero_block_used == 0, "Одночасні летальні тики ігнорують блок")
	var priest: DungeonRun = qa.fixture_case(PRIEST, 3)
	priest.battle.hp = 3
	qa.seed_status(priest.battle, S.LACERATION)
	var transformed: DungeonBattle.TurnResult = qa.exchange_case(priest, [])
	var production: bool = priest.battle.enemy.has("hp_after_seal")
	qa.check(transformed.periodic_enemy_hp == (3 if production else 2) and transformed.seal_broken
		and transformed.corruption_gained == 1 and priest.battle.hp == (11 if production else 1),
		"Летальний тик 3 активує фазу II")
	qa.advance_case(priest, 1, [])
	qa.check(priest.hero.energy == (4 if production else 3), "Летальний тик нараховує ЕН лише у штатному бою")
	var immune: DungeonRun = qa.fixture_case(PRIEST, 1, ["strike"])
	immune.battle.hp = 6
	qa.seed_status(immune.battle, S.LACERATION)
	var protected: DungeonBattle.TurnResult = qa.exchange_case(immune, ["strike"])
	qa.check(protected.periodic_enemy_hp == 0 and protected.seal_broken and immune.battle.statuses.count(S.LACERATION) == 1,
		"Невразливість витрачає належний тик без HP-втрати")
	var dead: DungeonRun = qa.fixture_case(GUARD, 0, ["strike"])
	dead.battle.hp = 1
	qa.seed_status(dead.battle, S.FLESH_ROT)
	var win: DungeonBattle.TurnResult = qa.exchange_case(dead, ["strike"])
	qa.check(win.periodic_hero_hp == 0 and win.hero_hp_lost == 7 and dead.phase == DungeonRun.Phase.REWARD,
		"Пряма перемога зберігає відповідь і скасовує тики")
	var fleeing: DungeonRun = qa.fixture_case(WHISPER, 4)
	var old := fleeing.battle
	qa.seed_status(old, S.FLESH_ROT)
	qa.check(fleeing.command("escape", null, fleeing.revision) and fleeing.command("flee", null, fleeing.revision)
		and old.statuses.active.is_empty() and fleeing.hero.hp == 32, "Втеча очищує тики без втрат HP")
