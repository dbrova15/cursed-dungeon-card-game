extends RefCounted

const Status := preload("res://game/battle/BattleStatuses.gd")
const HOUND := "enemy_bone_hound"
const SLAVE := "enemy_forgotten_slave"
const GUARD := "enemy_rotting_guard"
const ACOLYTE := "enemy_fallen_acolyte"
const WHISPER := "enemy_catacomb_whisper"
const PRIEST := "enemy_bone_priest"
const DEEP_CUT := "lab_deep_cut"
const INJURE := "lab_injuring_strike"
const BREAK := "lab_break_stance"
const PIERCE := "lab_piercing_strike"

static func run(qa) -> void:
	rounding(qa)
	delayed(qa)
	conditions(qa)
	periodic(qa)
	terminals(qa)

static func rounding(qa) -> void:
	for example: Array in [[6, 80, 100, 5], [9, 80, 100, 7], [5, 75, 100, 4], [6, 75, 100, 5],
			[3, 75, 100, 2], [8, 75, 100, 6], [6, 125, 100, 8], [6, 80, 125, 6], [7, 80, 125, 7]]:
		qa.check(Status.scale(example[0], example[1], example[2]) == example[3], "Округлення §7.4 · " + str(example))
	var fight: DungeonRun = qa.fixture_case(PRIEST, 3, ["vow", "lunge", "oath_strike"])
	fight.battle.block = 10
	fight.battle.attack_modifier = 2
	qa.seed_status(fight.battle, Status.MUSCLE_DECAY)
	qa.seed_status(fight.battle, Status.BREACHED_DEFENSE)
	var outcome: DungeonBattle.TurnResult = qa.exchange_case(fight, ["vow", "lunge", "oath_strike"])
	qa.check(outcome.attacks[0].damage == 13 and outcome.attacks[0].vs_block == 4 and outcome.attacks[0].empower == 3
		and outcome.attacks[1].damage == 13 and outcome.attacks[1].oath_block == 5, "Плоскі бонуси перед множниками й Випад до спливання блоку")
	var defense: DungeonRun = qa.fixture_case(SLAVE, 2, ["defend"], true)
	defense.hero.block = 10
	qa.seed_status(defense.battle, Status.BONE_WEAKNESS)
	var breach: DungeonBattle.TurnResult = qa.exchange_case(defense, ["defend"])
	qa.check(breach.card_effects[0].block == 4 and breach.hero_block_broken == 5 and breach.hero_block_used == 9
		and breach.hero_hp_lost == 1, "Неміч зменшує лише новий блок, Знак і Пролом спрацьовують окремо")
	var carry: DungeonRun = qa.fixture_case(SLAVE, 3, ["guarded_step"])
	carry.hero.block = 2
	qa.seed_status(carry.battle, Status.BONE_WEAKNESS)
	var kept: DungeonBattle.TurnResult = qa.exchange_case(carry, ["guarded_step"])
	qa.check(kept.card_effects[0].block == 5 and kept.hero_block_carried == 3, "Клятва переносить до 3 вцілілого блоку")

static func delayed(qa) -> void:
	var fight: DungeonRun = qa.fixture_case(ACOLYTE, 4, ["defend"])
	var first: DungeonBattle.TurnResult = qa.exchange_case(fight, ["defend"])
	qa.check(first.hero_hp_lost == 0 and fight.battle.statuses.count(Status.MUSCLE_DECAY) == 0
		and fight.battle.statuses.next_count(Status.MUSCLE_DECAY) == 2, "Тління планується через повний блок у T")
	for step in 3:
		qa.advance_case(fight, [3, 1, 0][step], ["strike"])
		var later: DungeonBattle.TurnResult = qa.exchange_case(fight, ["strike"])
		qa.check(int(later.attacks[0].damage) == (5 if step < 2 else 6), "Тління · обмін %d" % (step + 2))
	var refresh: DungeonRun = qa.fixture_case(SLAVE, 4, ["guarded_step"])
	qa.exchange_case(refresh, ["guarded_step"])
	qa.advance_case(refresh, 4, [])
	qa.exchange_case(refresh, [])
	qa.advance_case(refresh, 3, ["defend"])
	var weakened: DungeonBattle.TurnResult = qa.exchange_case(refresh, ["defend"])
	qa.check(weakened.card_effects[0].block == 4 and refresh.battle.statuses.count(Status.BONE_WEAKNESS) == 1,
		"Неміч оновлюється до 2, сила не накопичується")

static func exhaustion(qa) -> void:
	var fight: DungeonRun = qa.fixture_case(HOUND, 2, ["guarded_step"])
	var hit: DungeonBattle.TurnResult = qa.exchange_case(fight, ["guarded_step"])
	qa.check(hit.hero_hp_lost == 4 and hit.pounce_loss == 1 and not fight.battle.intent.has("energy_loss_on_hit"),
		"Наскок застосовує лише один штраф")
	qa.advance_case(fight, 3, [])
	qa.check(fight.hero.energy == 3 and fight.battle.statuses.count(Status.EXHAUSTION) == 1, "Бонус Кроку компенсує Виснаження")
	qa.exchange_case(fight, [])
	qa.advance_case(fight, 4, [])
	qa.check(fight.hero.energy == 3 and fight.battle.statuses.count(Status.EXHAUSTION) == 0, "Після T+1 штраф зникає")
	var blocked: DungeonRun = qa.fixture_case(HOUND, 2, ["defend", "defend"])
	qa.exchange_case(blocked, ["defend", "defend"])
	qa.advance_case(blocked, 3, [])
	qa.check(blocked.hero.energy == 3 and blocked.battle.statuses.count(Status.EXHAUSTION) == 0, "Повний блок Наскоку")

static func conditions(qa) -> void:
	var no_hp: DungeonRun = qa.fixture_case(GUARD, 3, [INJURE, DEEP_CUT, PIERCE])
	no_hp.battle.block = 12
	var none: DungeonBattle.TurnResult = qa.exchange_case(no_hp, [INJURE, DEEP_CUT, PIERCE])
	qa.check(none.enemy_hp_lost == 0 and none.status_events.filter(func(event): return event.kind == "application" and event.failure == "no_hp_loss").size() == 3,
		"Три фізичні стани не проходять крізь повний блок")
	var broken: DungeonRun = qa.fixture_case(GUARD, 3, [BREAK, "lunge"])
	broken.battle.block = 12
	var attack: DungeonBattle.TurnResult = qa.exchange_case(broken, [BREAK, "lunge"])
	qa.check(attack.attacks[1].damage == 8 and attack.enemy_hp_lost == 0 and attack.enemy_block_gained == 5
		and broken.battle.statuses.count(Status.BROKEN_STANCE) == 1, "Зрив Стійки не знімає накопичений блок, новий 6→5")
	var piercing: DungeonRun = qa.fixture_case(GUARD, 3, [PIERCE, "strike"])
	var hits: DungeonBattle.TurnResult = qa.exchange_case(piercing, [PIERCE, "strike"])
	qa.check(hits.attacks[0].damage == 4 and hits.attacks[1].damage == 8, "Пробивний Удар посилює лише наступну атаку")
	var priest: DungeonRun = qa.fixture_case(PRIEST, 1, [PIERCE])
	priest.battle.hp = 1
	var protected: DungeonBattle.TurnResult = qa.exchange_case(priest, [PIERCE])
	qa.check(protected.seal_broken and protected.attacks[0].hp_lost == 0 and not protected.card_effects[0].status_applied,
		"Перший смертельний удар 1→1 не накладає фізичний стан")

static func periodic(qa) -> void:
	var rot: DungeonRun = qa.fixture_case(WHISPER, 4, ["defend", DEEP_CUT])
	var first: DungeonBattle.TurnResult = qa.exchange_case(rot, ["defend", DEEP_CUT])
	qa.check(first.hero_hp_lost == 0 and first.periodic_hero_hp == 0 and first.periodic_enemy_hp == 0
		and first.corruption_gained == 0 and rot.battle.ignore_corruption, "Обидва періодичні стани відкладено, пасив Скверни збережено")
	for step in 4:
		qa.advance_case(rot, [3, 1, 3, 1][step], ["guarded_step"])
		var later: DungeonBattle.TurnResult = qa.exchange_case(rot, ["guarded_step"])
		var expected := 2 if step < 3 else 0
		qa.check(later.periodic_enemy_hp == expected and later.periodic_hero_hp == expected, "Обидва тики · обмін %d" % (step + 2))
	var refresh: DungeonRun = qa.fixture_case(WHISPER, 4, [DEEP_CUT])
	qa.exchange_case(refresh, [DEEP_CUT])
	qa.advance_case(refresh, 4, [])
	var next: DungeonBattle.TurnResult = qa.exchange_case(refresh, [])
	qa.check(next.periodic_hero_hp == 2 and next.periodic_enemy_hp == 2
		and refresh.battle.statuses.next_count(Status.FLESH_ROT) == 3, "Повторне гниття зберігає рівно один належний тик і поновлює залишок")
	var immune: DungeonRun = qa.fixture_case(PRIEST, 1, ["strike"])
	immune.battle.hp = 5
	qa.seed_status(immune.battle, Status.LACERATION)
	var shield: DungeonBattle.TurnResult = qa.exchange_case(immune, ["strike"])
	qa.check(shield.seal_broken and shield.periodic_enemy_hp == 0 and immune.battle.statuses.count(Status.LACERATION) == 2,
		"Поточна невразливість скасовує шкоду, витрачає один тик")

static func terminals(qa) -> void:
	var death: DungeonRun = qa.fixture_case(GUARD, 3)
	death.hero.hp = 2
	death.battle.hp = 2
	death.hero.block = 5
	qa.seed_status(death.battle, Status.FLESH_ROT)
	qa.seed_status(death.battle, Status.LACERATION)
	var tied: DungeonBattle.TurnResult = qa.exchange_case(death, [])
	qa.check(death.phase == DungeonRun.Phase.LOST and tied.periodic_enemy_hp == 2 and tied.periodic_hero_hp == 2
		and tied.hero_block_used == 0 and tied.enemy_block_gained == 6 and death.battle.statuses.active.is_empty(),
		"Обидва тики ігнорують блок, загибель героя має пріоритет")
	var direct: DungeonRun = qa.fixture_case(GUARD, 0, ["strike"])
	direct.battle.hp = 2
	qa.seed_status(direct.battle, Status.FLESH_ROT)
	var finished: DungeonBattle.TurnResult = qa.exchange_case(direct, ["strike"])
	qa.check(finished.hero_hp_lost == 7 and finished.periodic_hero_hp == 0 and direct.phase == DungeonRun.Phase.REWARD,
		"Летальна пряма атака зберігає відповідь без завершального тика")
	var priest: DungeonRun = qa.fixture_case(PRIEST, 3)
	priest.battle.hp = 2
	qa.seed_status(priest.battle, Status.LACERATION)
	var transition: DungeonBattle.TurnResult = qa.exchange_case(priest, [])
	qa.check(transition.seal_broken and transition.periodic_enemy_hp == 1 and priest.battle.hp == 1
		and transition.corruption_gained == 1 and priest.battle.turn_history.size() == 1
		and priest.battle.prepared_bonus().has("status"), "Тик переводить Жерця в II фазу й зберігає підготовку")
	var fleeing: DungeonRun = qa.fixture_case(GUARD, 3)
	qa.exchange_case(fleeing, [])
	qa.advance_case(fleeing, 0, [])
	var old := fleeing.battle
	qa.seed_status(old, Status.FLESH_ROT)
	var hero_hp := fleeing.hero.hp
	qa.check(fleeing.command("escape", null, fleeing.revision) and fleeing.command("cancel", null, fleeing.revision)
		and old.statuses.count(Status.FLESH_ROT) == 3 and not old.prepared_bonus().is_empty(), "Скасована втеча зберігає ефекти")
	qa.check(fleeing.command("escape", null, fleeing.revision) and fleeing.command("flee", null, fleeing.revision)
		and old.statuses.active.is_empty() and old.statuses.pending.is_empty() and old.prepared_bonus().is_empty()
		and fleeing.hero.hp == hero_hp and fleeing.battle.statuses == null, "Підтверджена втеча очищує ефекти й не запускає тики")
