extends RefCounted

const P := DungeonRun.Phase
const GUARD := "enemy_rotting_guard"
const HOUND := "enemy_bone_hound"
const SLAVE := "enemy_forgotten_slave"
const WHISPER := "enemy_catacomb_whisper"
const ACOLYTE := "enemy_fallen_acolyte"
const BOSS := "enemy_bone_priest"
var check: Callable

func _init(assertion: Callable):
	check = assertion

func verify() -> void:
	check_intents()
	check_mulligan()
	check_preparation()
	check_priest_actions()
	check_priest_transition()
	check_whisper()
	check_ordered_forecast()
	check_next_turn_forecast()
	check_forecast_terminal_effects()

func make_run(id: String, face := 1, gear := false) -> DungeonRun:
	var run := DungeonRun.new()
	run.start(11)
	if gear:
		run.equipment.append("endurance_mark")
	run.encounter(id)
	run.face = face
	run.finish_roll(run.roll_id)
	return run

func check_intents() -> void:
	for face in range(1, 7):
		var run := make_run(GUARD, face)
		check.call(run.battle.intent.name == run.battle.enemy.actions[(face - 1) >> 1].name,
			"Намір за гранню %d" % face)
	var normal := make_run(HOUND, 1, true).battle
	check.call(normal.intent.hit_damage == [5, 7] and EnemyIntent.damage_text(normal.intent) == "5 + 7",
		"Пес і Знак показують два різні значення")
	normal.player.block = 6
	normal.end_turn()
	check.call(normal.player.hp == 26 and normal.turn_history[0].hero_block_used == 6
		and normal.first_hit_reduction == 0, "Два удари витрачають блок окремо, Знак одноразовий")
	normal.begin_turn(0)
	check.call(normal.intent.hit_damage == [7, 7], "Другий намір без знижки")
	var second_fight := make_run(HOUND, 1, true)
	second_fight.battle.end_turn()
	second_fight.encounter(HOUND)
	second_fight.battle.begin_turn(0)
	check.call(second_fight.battle.intent.hit_damage == [5,7], "Знак відновлюється у новому бою")
	for starting_block in [0, 5, 6, 7, 10, 18, 21]:
		var battle := make_run(SLAVE, 6).battle
		battle.player.block = starting_block
		battle.end_turn()
		var remainder := maxi(0, starting_block - 6)
		var lost := maxi(0, 6 - starting_block) + maxi(0, 6 - (remainder >> 1))
		check.call(battle.turn_history[0].hero_hp_lost == lost
			and battle.turn_history[0].hero_block_broken == remainder - (remainder >> 1),
			"Пролом при %d блоку" % starting_block)
	for action in 3:
		var battle := make_run(ACOLYTE, action * 2 + 1).battle
		check.call(battle.intent.hit_damage.front() == [8,6,11][action], "Послушник, перший обмін · %d" % action)
		battle.end_turn()
		battle.begin_turn(action)
		check.call(battle.intent.hit_damage.front() == [10,8,15][action] and battle.intent.block == [0,4,0][action],
			"Послушник, хід без атаки · %d" % action)
		battle.prepared.assign(["strike"])
		battle.end_turn()
		battle.begin_turn(action)
		check.call(battle.intent.hit_damage.front() == [8,6,11][action], "Послушник після атаки · %d" % action)
	for guard in [9,10]:
		var battle := make_run(HOUND,5).battle
		battle.player.block = guard
		battle.end_turn()
		battle.begin_turn(0)
		check.call(battle.player.energy == (2 if guard == 9 else 3), "Наскок при %d блоку" % guard)

func check_mulligan() -> void:
	var run := make_run(GUARD)
	var battle := run.battle
	battle.deck.hand.assign(["corruption","strike","strike","strike","defend"])
	battle.deck.draw_pile.assign(["vow", "defend"])
	battle.deck.discard_pile.assign(["lunge", "guarded_step"])
	var indices := [0, 1, 2, 3]
	run.hero.hp = 4
	var copy := battle.deck.hand.duplicate()
	var rng_state := run.rng.state
	var version := run.revision
	check.call(battle.mulligan_preview(indices).cost == 4 and not run.command("keep", indices, version)
		and not run.command("keep", [1, 1], version) and not run.command("keep", [0,1,2,3,4], version)
		and battle.deck.hand == copy and run.rng.state == rng_state and run.revision == version,
		"Смертельна ціна, дублі та недостатній запас не змінюють стан")
	run.hero.hp = 5
	check.call(run.command("keep", indices, version) and run.hero.hp == 1 and battle.deck.hand.size() == 5
		and battle.deck.hand.count("strike") == 0 and battle.deck.discard_pile.count("strike") == 3
		and battle.deck.discard_pile.count("corruption") == 1 and run.cards.size() == 14,
		"Платна заміна використовує обидва стоси й не повертає вибрані екземпляри")
	check.call(not battle.mulligan([]), "Повторна заміна недоступна")
	var keep := make_run(GUARD)
	check.call(keep.command("keep", [], keep.revision) and keep.hero.hp == 32, "Рука залишається безкоштовно")
	var maximum := make_run(GUARD)
	var initial := maximum.battle.deck.draw_pile.size()
	check.call(maximum.command("keep", [0,1,2,3,4], maximum.revision) and maximum.hero.hp == 26
		and maximum.battle.deck.draw_pile.size() == initial - 5, "П’ять звичайних замін зі знижкою на дві")

func check_preparation() -> void:
	var battle := make_run(GUARD).battle
	battle.deck.hand.assign(["vow","vow","lunge"])
	battle.block = 2
	for index in 3:
		battle.prepare(0)
	check.call(battle.hp == 25 and battle.player.block == 0 and battle.prepared.size() == 3, "Підготовка відкладає ефекти")
	check.call(battle.undo(2) and battle.player.energy == 1 and battle.prepare(0), "Повернення віддає енергію")
	battle.end_turn()
	var result := battle.turn_history[0]
	check.call(battle.hp == 13 and result.enemy_block_used == 2 and result.hero_block_used == 6,
		"Дві Обітниці, Випад і журнал обміну")
	for energy in [0,1]:
		battle = make_run(GUARD).battle
		battle.player.block = 11
		battle.player.energy = energy
		battle.end_turn()
		check.call(battle.player.block == 3 * energy and battle.player.energy == 0, "Клятва при %d енергії" % energy)
	battle = make_run(GUARD).battle
	battle.prepared.assign(["restrained_step","guarded_step","guarded_step","step_back"])
	battle.end_turn()
	check.call(battle.next_energy == 1 and battle.next_draw == 3, "Кроки комбінуються, енергетичний бонус один раз")
	battle.begin_turn(0)
	check.call(battle.deck.hand.size() == 7 and battle.player.energy == 4 and battle.next_draw == 0, "Наступний хід · сім карт і чотири енергії")
	battle = make_run(GUARD).battle
	battle.prepared.assign(["restrained_step","guarded_step","strike"])
	battle.end_turn()
	check.call(battle.next_draw == 0 and battle.next_energy == 0, "Пізніша атака вимикає обидві умови без атак")
	battle = make_run(GUARD).battle
	battle.player.energy = 0
	battle.deck.hand.assign(["strike","corruption","dark_resolve"])
	check.call(not battle.prepare(0) and not battle.prepare(1) and battle.prepare(2) and battle.undo(0)
		and battle.player.energy == 0 and battle.prepare(2), "Карти за нуль доступні без енергії, Скверна і дорожчі відхиляються")
	battle.end_turn()
	check.call(battle.next_draw == 2 and battle.collection.count("corruption") == 1
		and battle.deck.discard_pile.count("corruption") == 2, "Рішучість додає одну постійну Скверну і бонус добору")
	battle = make_run(GUARD).battle
	battle.prepared.assign(["defend","oath_strike"])
	battle.end_turn()
	check.call(battle.turn_history[0].enemy_hp_lost == 11, "Клятвений Удар бачить вже отриманий блок")

func check_priest_actions() -> void:
	for face in range(1, 7):
		var battle := make_run(BOSS, face).battle
		var action := (face - 1) >> 1
		check.call(battle.seal and battle.hp == 30 and battle.intent_slot == action
			and battle.intent.hit_damage == [[16], [7], [14]][action]
			and battle.intent.block == [0, 3, 0][action]
			and not battle.intent.has("corruption_after_seal"), "Жрець, фаза I · грань %d" % face)
	var battle := make_run(BOSS, 3).battle
	battle.player.block = 7
	battle.end_turn()
	check.call(battle.player.hp == 32 and battle.block == 3, "Блок героя поглинає B, Жрець отримує 3 Блоку")
	battle.begin_turn(0)
	battle.prepared.assign(["strike"])
	battle.end_turn()
	check.call(battle.turn_history[1].enemy_block_used == 3 and battle.block == 0
		and battle.turn_history[1].hero_hp_lost == 16, "Блок Жерця працює на наступному обміні та скидається")
	for action in 3:
		battle = make_run(BOSS).battle
		battle.seal = false
		battle.begin_turn(action)
		battle.player.block = 18
		battle.end_turn()
		check.call(battle.intent.hit_damage == [[16], [7], [18]][action]
			and battle.block == [0, 3, 0][action] and battle.player.hp == 32
			and battle.collection.count("corruption") == int(action == 2)
			and battle.deck.discard_pile.count("corruption") == int(action == 2),
			"Жрець, фаза II · дія %d, Скверна від C проходить крізь повний Блок" % action)

func check_priest_transition() -> void:
	var run := make_run(BOSS, 5)
	run.room = 7
	var battle := run.battle
	battle.hp = 1
	battle.prepared.assign(["strike","strike","strike"])
	run.hero.block = 14
	battle.end_turn()
	check.call(battle.hp == 1 and not battle.seal and battle.intent.hit_damage == [14]
		and battle.turn_history[0].seal_broken and battle.turn_history[0].intent_slot == 2
		and run.cards.count("corruption") == 1 and battle.deck.discard_pile.count("corruption") == 1
		and run.hero.hp == 32, "Воля Гнилого Бога, захист від решти атак і незмінний намір C")
	battle.begin_turn(2)
	check.call(battle.intent.hit_damage == [18] and not battle.seal_broken_this_round,
		"З наступного ходу Гнів завдає 18 і захист Жерця зникає")
	battle.prepared.assign(["strike"])
	run.hero.hp = 18
	run.phase = P.PLAY
	run.command("end", null, run.revision)
	check.call(run.phase == P.LOST and battle.hp == 0 and run.hero.hp == 0 and run.cards.count("corruption") == 1
		and not battle.turn_history[1].seal_broken,
		"Одночасна смерть · поразка без Скверни за виживання")
	run = make_run(BOSS, 5)
	run.room = 7
	battle = run.battle
	battle.seal = false
	battle.hp = 1
	battle.begin_turn(2)
	battle.prepared.assign(["strike"])
	run.hero.hp = 19
	run.phase = P.PLAY
	run.command("end", null, run.revision)
	check.call(run.phase == P.WON and run.hero.hp == 1 and run.cards.count("corruption") == 1
		and run.reward_ids.is_empty(), "Остаточна відповідь боса при перемозі без нагороди")

func check_whisper() -> void:
	var battle := make_run(WHISPER, 5).battle
	battle.player.block = 7
	battle.end_turn()
	check.call(battle.ignore_corruption and battle.collection.count("corruption") == 0, "Повністю заблокована Хвиля зберігає захист")
	battle.begin_turn(2)
	battle.player.block = 3
	battle.end_turn()
	check.call(not battle.ignore_corruption and battle.collection.count("corruption") == 1
		and battle.turn_history[1].hero_hp_lost == 4, "Перше зараження Хвилею на дві дає одну")
	battle.begin_turn(2)
	battle.player.block = 0
	battle.end_turn()
	check.call(battle.collection.count("corruption") == 3, "Повторна Хвиля додає дві")
	battle = make_run(WHISPER).battle
	battle.player.block = 6
	battle.end_turn()
	check.call(not battle.ignore_corruption and battle.collection.count("corruption") == 0, "Перша Скверна A ігнорується навіть при повному блоці")
	battle.begin_turn(0)
	battle.end_turn()
	check.call(battle.collection.count("corruption") == 1, "Наступна Скверна A додається")
	battle = make_run(WHISPER, 5).battle
	battle.player.hp = 7
	battle.end_turn()
	check.call(battle.player.hp == 0 and battle.collection.count("corruption") == 0
		and battle.ignore_corruption, "Летальна Хвиля не додає Скверну")

func check_ordered_forecast() -> void:
	var run := make_run(GUARD, 3)
	var battle := run.battle
	check.call(battle.block == 0 and BattlePreview.calculate(battle).next_turn.enemy_block == 2,
		"Прикритий удар планує блок, не змінюючи активний блок")
	battle.block = 2
	battle.prepared.assign(["lunge"])
	var attack: Dictionary = BattlePreview.calculate(battle).result.attacks[0]
	check.call(attack.damage == 8 and attack.blocked == 2 and attack.hp_lost == 6,
		"Прогноз Випаду розрізняє сумарну шкоду, блок і HP")
	battle.prepared.assign(["strike", "lunge"])
	check.call(BattlePreview.calculate(battle).result.attacks[1].damage == 4,
		"Випад у прогнозі враховує блок, знищений попередньою картою")
	battle.prepared.assign(["vow", "vow", "lunge", "oath_strike", "dark_resolve"])
	var rng_state := run.rng.state
	var piles := [battle.deck.hand.duplicate(), battle.deck.draw_pile.duplicate(), battle.deck.discard_pile.duplicate()]
	var cards := run.cards.duplicate()
	var forecast := BattlePreview.calculate(battle)
	var result := forecast.result as DungeonBattle.TurnResult
	check.call(result.attacks[0].damage == 14 and result.attacks[0].empower == 6
		and result.attacks[1].damage == 11 and result.attacks[1].oath_block == 5,
		"Прогноз двох Обітниць і Клятвеного Удару враховує порядок")
	check.call(run.rng.state == rng_state and run.cards == cards and run.hero.block == 0
		and run.hero.energy == 3 and battle.block == 2 and battle.hp == 25 and battle.prepared.size() == 5
		and battle.turn_history.is_empty() and piles == [battle.deck.hand, battle.deck.draw_pile, battle.deck.discard_pile],
		"Повний прогноз із додаванням Скверни зберігає стан героя, ворога, колоди й RNG")
	battle.end_turn()
	var resolved: DungeonBattle.TurnResult = battle.turn_history.back()
	check.call(resolved.attacks == result.attacks and resolved.corruption_gained == 1
		and resolved.enemy_block_gained == 2 and run.rng.state == rng_state,
		"Підтвердження дає ті самі результати атак, Скверни й набутого блоку")

func check_next_turn_forecast() -> void:
	var battle := make_run(HOUND, 5).battle
	battle.prepared.assign(["guarded_step"])
	var forecast := BattlePreview.calculate(battle)
	check.call(forecast.result.pounce_loss == 1 and forecast.result.step_energy == 1 and forecast.next_turn.energy == 3,
		"Наскок і Вартовий Крок компенсують один одного")
	battle.player.block = 4
	forecast = BattlePreview.calculate(battle)
	check.call(forecast.result.pounce_loss == 0 and forecast.next_turn.energy == 4,
		"Повністю заблокований Наскок зберігає +1 енергії")
	battle.prepared.assign(["guarded_step", "guarded_step"])
	check.call(BattlePreview.calculate(battle).next_turn.energy == 4, "Два Вартові Кроки дають +1 енергії")
	battle.prepared.assign(["guarded_step", "strike"])
	check.call(BattlePreview.calculate(battle).next_turn.energy == 3, "Пізніша атака скасовує бонус Вартового Кроку")
	battle = make_run(GUARD).battle
	battle.player.block = 11
	battle.player.energy = 1
	battle.prepared.assign(["step_back", "dark_resolve"])
	battle.scheduled_energy[1] = 1
	forecast = BattlePreview.calculate(battle)
	check.call(forecast.next_turn == {"energy": 4, "draw": 7, "bonus_draw": 2, "hero_block": 3, "enemy_block": 0}
		and forecast.result.card_effects[1].draw == 0, "Добір обмежений, Клятва переносить блок, бонус події враховано")
	battle.player.energy = 0
	battle.deck.hand.clear()
	battle.deck.draw_pile.clear()
	forecast = BattlePreview.calculate(battle)
	check.call(forecast.next_turn.hero_block == 0 and forecast.next_turn.draw == 3,
		"Без енергії блок не переноситься, а добір обмежений картами зі скиду")

func check_forecast_terminal_effects() -> void:
	var battle := make_run(WHISPER, 5).battle
	battle.player.block = 7
	var forecast := BattlePreview.calculate(battle)
	check.call(not forecast.result.corruption_ignored and forecast.result.corruption_gained == 0,
		"Блокована Хвиля не загрожує Скверною й зберігає захист")
	battle.player.block = 0
	forecast = BattlePreview.calculate(battle)
	check.call(battle.ignore_corruption and forecast.result.corruption_ignored and forecast.result.corruption_gained == 1,
		"Хвиля витрачає захист і дає одну Скверну лише в ізольованому прогнозі")
	battle.player.hp = 7
	forecast = BattlePreview.calculate(battle)
	check.call(forecast.next_turn.is_empty() and forecast.result.corruption_gained == 0,
		"За летальної відповіді Шепоту немає добору чи зараження")
	battle = make_run(BOSS, 5).battle
	battle.hp = 1
	battle.prepared.assign(["strike", "strike"])
	forecast = BattlePreview.calculate(battle)
	check.call(forecast.result.seal_broken and forecast.result.attacks[1].immune
		and forecast.result.hero_hp_lost == 14 and not forecast.next_turn.is_empty() and battle.seal,
		"Прогноз захисту Жерця зберігає оголошений намір і не витрачає Волю")
	battle.seal = false
	forecast = BattlePreview.calculate(battle)
	check.call(forecast.next_turn.is_empty() and forecast.result.hero_hp_lost == 14,
		"Після остаточного добивання ворог відповідає, а наступний хід відсутній")
