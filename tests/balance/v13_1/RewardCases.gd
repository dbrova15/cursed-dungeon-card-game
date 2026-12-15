extends RefCounted

const Pool := preload("res://game/run/RewardPositions.gd")
const View := preload("res://tests/balance/DecisionView.gd")
const SCROLL := "purification_scroll"
const RITUAL := "forbidden_ritual"
const MARK := "endurance_mark"

static func run(qa) -> void:
	var trial := DungeonRun.new()
	trial.start(53, "normal")
	var level := trial.rules
	var positions: Array = level.reward_positions
	var unique := {}
	var keys := {}
	for position: Dictionary in positions:
		unique[position.id] = int(unique.get(position.id, 0)) + 1
		keys[position.key] = true
	qa.check(positions.size() == 28 and keys.size() == 28 and unique.size() == 21, "28 унікальних позицій, 21 вид")
	var right := true
	for id: String in level.rewards:
		right = right and unique[id] == (1 if Registry.get_reward(id).type == "active" else 2)
	qa.check(right, "14 бойових одиничних і 7 небойових подвійних")
	var filtered := Pool.eligible(positions, level.rewards.filter(trial.reward_available))
	qa.check(filtered.size() == 24 and filtered.all(func(p: Dictionary) -> bool: return p.id not in [SCROLL, RITUAL]),
		"Відсутність Скверни відсіює всі чотири позиції очищення")
	distribution(qa, positions, 14.0 / 28.0, 30719)
	distribution(qa, filtered, 14.0 / 24.0, 30721)
	commands(qa, trial)
	short_offer(qa, level)

static func distribution(qa, positions: Array, expected: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var count := 0
	var distinct := true
	const SAMPLES := 20000
	for i in SAMPLES:
		var draws := Pool.draw(positions, 3, rng)
		count += int(Registry.get_reward(draws[0]).type == "active")
		distinct = distinct and draws.size() == 3 and draws[0] != draws[1] and draws[0] != draws[2] and draws[1] != draws[2]
	var actual := float(count) / SAMPLES
	print("Перший витяг · %d/%d бойових · очікування %.4f" % [count, SAMPLES, expected])
	qa.check(distinct and absf(actual - expected) < 0.02, "Розподіл і дедуплікація пулу %d" % positions.size())

static func commands(qa, trial: DungeonRun) -> void:
	trial.observe_metrics = true
	trial.observe_reward_pool = true
	trial.cards.append("corruption")
	trial.hero.hp = 4
	qa.check(not trial.reward_available(RITUAL) and trial.reward_available(SCROLL), "Ритуал потребує 5 HP")
	trial.hero.hp = 3
	qa.check(not trial.reward_available("purified_vow"), "Очищений Обіт потребує 4 HP")
	trial.hero.hp = 5
	trial.open_rewards("fixture")
	var offer: Dictionary = trial.metrics_trace.back()
	qa.check(not offer.filtered.has(SCROLL) and not offer.filtered.has(RITUAL), "Доступна Скверна повертає позиції")
	trial.reward_ids.assign([RITUAL])
	qa.check(trial.command("reward", RITUAL, trial.revision) and trial.hero.hp == 1 and "corruption" not in trial.cards,
		"Ритуал разово списує 4 HP і може прибрати одну Скверну")
	trial.hero.hp = 30
	trial.open_rewards("fixture")
	trial.reward_ids.assign(["rest"])
	qa.check(trial.command("reward", "rest", trial.revision) and trial.hero.hp == 32, "Лікування обмежене 32 HP")
	qa.check(trial.reward_available("rest"), "Одноразовий тип доступний у новому вікні")
	trial.open_rewards("fixture")
	trial.reward_ids.assign([MARK])
	qa.check(trial.command("reward", MARK, trial.revision) and trial.equipment.count(MARK) == 1, "Один канонічний пасив")
	trial.open_rewards("fixture")
	var later: Dictionary = trial.metrics_trace.back()
	qa.check(later.filtered.get(MARK) == "equipped" and not trial.reward_available(MARK), "Обидві позиції пасиву відсіюються назавжди")
	trial.reward_ids.assign([MARK])
	qa.check(not trial.command("reward", MARK, trial.revision) and trial.equipment.count(MARK) == 1, "Стара пропозиція не обходить перевірку")
	trial.cards.assign(["corruption"])
	qa.check(not trial.reward_available(SCROLL) and not trial.reward_available(RITUAL), "Остання карта не видаляється")

static func short_offer(qa, level: Dictionary) -> void:
	var trial := DungeonRun.new()
	trial.start(4, "normal")
	trial.rules = level.duplicate(true)
	trial.rules.rewards = ["rest", SCROLL, "hollow_gaze"]
	trial.rules.reward_positions = Pool.build(trial.rules.rewards, trial.rules.rewards)
	var before := trial.rng.state
	trial.open_rewards("fixture")
	qa.check(trial.reward_ids == ["rest", "hollow_gaze"] and trial.rng.state == before,
		"За нестачі повертається доступний перелік без нового кидка")
	qa.check(View.reward_options(trial, true) == [{"slot": 0}, {"slot": 1}], "Скорочене вікно у v13.1 також сліпе")
