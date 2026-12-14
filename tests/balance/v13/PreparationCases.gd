extends RefCounted

const Status := preload("res://game/battle/BattleStatuses.gd")
const GUARD := "enemy_rotting_guard"
const HOUND := "enemy_bone_hound"
const PRIEST := "enemy_bone_priest"
const INTERRUPT := "lab_interrupting_strike"
const INJURE := "lab_injuring_strike"

static func run(qa) -> void:
	damage_and_refresh(qa)
	disruptions(qa)
	ritual(qa)
	telemetry(qa)

static func damage_and_refresh(qa) -> void:
	var fight: DungeonRun = qa.fixture_case(GUARD, 3, [], true)
	var defense: DungeonBattle.TurnResult = qa.exchange_case(fight, [])
	qa.check(defense.enemy_block_gained == 6 and fight.battle.first_hit_reduction == 2 and fight.battle.prepared_bonus().damage == 4,
		"Чиста D створює +4 і зберігає Знак")
	qa.advance_case(fight, 3, [])
	qa.exchange_case(fight, [])
	qa.advance_case(fight, 4, [INJURE])
	qa.check(fight.battle.announced_response().hit_damage == [6, 4], "Повторна D не подвоїла бонус, E зі Знаком · 6+4")
	fight.battle.block = 0
	var reduced: DungeonBattle.TurnResult = qa.exchange_case(fight, [INJURE])
	qa.check(reduced.response.hit_damage == [4, 3] and reduced.hero_hp_lost == 7 and fight.battle.prepared_bonus().is_empty(),
		"Травмування округлює кожен удар після +4, Знак віднімається в кінці")
	qa.advance_case(fight, 0, [])
	var next: DungeonBattle.TurnResult = qa.exchange_case(fight, [])
	qa.check(next.hero_hp_lost == 6 and fight.battle.statuses.count(Status.INJURY) == 0,
		"Травмування також послаблює наступну відповідь, підготовку витрачено")
	var hound: DungeonRun = qa.fixture_case(HOUND, 3)
	qa.exchange_case(hound, [])
	qa.advance_case(hound, 0, [])
	var bite: DungeonBattle.TurnResult = qa.exchange_case(hound, [])
	qa.check(bite.response.hit_damage == [10, 7], "Пес додає +3 лише до першого укусу")

static func disruptions(qa) -> void:
	var fight: DungeonRun = qa.fixture_case(GUARD, 3)
	qa.exchange_case(fight, [])
	qa.advance_case(fight, 2, [INTERRUPT])
	qa.check(fight.battle.announced_response().hit_damage == [16], "Сторож D→C оголошує 12+4")
	var removed: DungeonBattle.TurnResult = qa.exchange_case(fight, [INTERRUPT])
	qa.check(removed.enemy_hp_lost == 0 and removed.hero_hp_lost == 12 and removed.card_effects[0].disrupted,
		"Переривальний Удар крізь повний блок скасовує +4 і зберігає C")
	var twice: DungeonRun = qa.fixture_case(GUARD, 3, [INTERRUPT])
	var empty: DungeonBattle.TurnResult = qa.exchange_case(twice, [INTERRUPT])
	qa.check(not empty.card_effects[0].disrupted and twice.battle.prepared_bonus().damage == 4, "Зрив без цілі не забороняє нову D")
	qa.advance_case(twice, 3, [INTERRUPT])
	var repeated: DungeonBattle.TurnResult = qa.exchange_case(twice, [INTERRUPT])
	qa.check(repeated.card_effects[0].disrupted and twice.battle.prepared_bonus().damage == 4, "D після зриву створює нову підготовку")
	var priest: DungeonRun = qa.fixture_case(PRIEST, 2, [INTERRUPT])
	priest.battle.hp = 3
	var transition: DungeonBattle.TurnResult = qa.exchange_case(priest, [INTERRUPT])
	qa.check(transition.seal_broken and transition.hero_hp_lost == 14 and transition.corruption_gained == 1,
		"Зрив не впливає на пасив Жерця й оголошену фазу C")

static func ritual(qa) -> void:
	var fight: DungeonRun = qa.fixture_case(PRIEST, 3)
	qa.exchange_case(fight, [])
	qa.advance_case(fight, 4, ["defend", "defend"])
	var applied: DungeonBattle.TurnResult = qa.exchange_case(fight, ["defend", "defend"])
	qa.check(applied.hero_hp_lost == 0 and applied.status_events.size() == 1
		and fight.battle.statuses.next_count(Status.FLESH_ROT) == 3 and fight.battle.prepared_bonus().is_empty(),
		"Ритуал накладає одне гниття через повний блок мультиатаки")
	var interrupted: DungeonRun = qa.fixture_case(PRIEST, 3)
	qa.exchange_case(interrupted, [])
	qa.advance_case(interrupted, 1, [INTERRUPT])
	var canceled: DungeonBattle.TurnResult = qa.exchange_case(interrupted, [INTERRUPT])
	qa.check(canceled.hero_hp_lost == 7 and canceled.status_events.is_empty() and canceled.card_effects[0].disrupted,
		"Зрив скасовує ритуал, щит і базова атака B зберігаються")
	var slain: DungeonRun = qa.fixture_case(PRIEST, 3)
	qa.exchange_case(slain, [])
	qa.advance_case(slain, 0, [])
	slain.hero.hp = 3
	var lethal: DungeonBattle.TurnResult = qa.exchange_case(slain, [])
	qa.check(lethal.status_events.size() == 1 and lethal.status_events[0].failure == "hero_dead",
		"Ритуал не накладає стан після загибелі героя")

static func telemetry(qa) -> void:
	var observed: DungeonRun = qa.fixture_case(GUARD, 3, [INJURE])
	var silent: DungeonRun = qa.fixture_case(GUARD, 3, [INJURE])
	silent.observe_metrics = false
	silent.battle.observe_metrics = false
	qa.exchange_case(observed, [INJURE])
	qa.exchange_case(silent, [INJURE])
	qa.advance_case(observed, 4, [INTERRUPT])
	qa.advance_case(silent, 4, [INTERRUPT])
	var measured: DungeonBattle.TurnResult = qa.exchange_case(observed, [INTERRUPT])
	var plain: DungeonBattle.TurnResult = qa.exchange_case(silent, [INTERRUPT])
	qa.check(not measured.preparation_events.is_empty() and plain.preparation_events.is_empty()
		and qa.fingerprint(observed.battle) == qa.fingerprint(silent.battle)
		and observed.face == silent.face and observed.rng.state == silent.rng.state, "Спостереження не змінює стан, дію або RNG")
