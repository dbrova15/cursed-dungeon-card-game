extends RefCounted

const Lab := preload("res://tests/balance/v13/LabProfile.gd")
const View := preload("res://tests/balance/DecisionView.gd")

static func run(qa) -> void:
	var expected := {}
	for id: String in Lab.CONTROLS + Lab.SINGLE_ENEMY + ["N"] + Lab.HERO_SET + ["F"]:
		expected[id] = 14 if id == "B0" else 21 if id == "F" else 17 if id in Lab.HERO_SET else 16
	var inherited: Dictionary = qa.lab.activate("E1")
	var base: Dictionary = qa.activate("B0", 14)
	qa.check(base.get("effective_sha256", "") == inherited.effective_sha256, "B0 відтворює валідований пакет E1")
	for id: String in expected:
		qa.activate(id, expected[id])
		var run := DungeonRun.new()
		qa.check(run.start(0, "normal") and run.cards.size() == 14 and "corruption" not in run.cards
			and run.route.size() == 8 and run.hero.hp == 32, "Успадкована база · " + id)
		var cards := Registry.cards_by_id
		var count := 0
		for model: Dictionary in cards.values():
			count += int(model.effects.has("status") or model.effects.has("disruption"))
		qa.check(count == expected[id] - (14 if id == "B0" else 16), "Незалежність набору ефектів героя · " + id)
	for seed in [0, 5, 17, 81]:
		for difficulty in ["easy", "normal", "hardcore"]:
			var e1 := DungeonRun.new()
			qa.lab.activate("E1")
			e1.start(seed, difficulty)
			qa.experimental.activate("V13-F")
			var full := DungeonRun.new()
			full.start(seed, difficulty)
			qa.check(e1.route == full.route and e1.rng.state == full.rng.state, "Початковий маршрут, RNG і події · " + str(seed) + " · " + difficulty)
	verify_rewards(qa)
	verify_invalid(qa)

static func verify_rewards(qa) -> void:
	var fight := DungeonRun.new()
	fight.start(7, "normal")
	qa.check(not fight.reward_available("purification_scroll") and not fight.reward_available("forbidden_ritual"),
		"Очищення недоступне за відсутності Скверни")
	fight.cards.append("corruption")
	qa.check(fight.reward_available("purification_scroll") and fight.reward_available("forbidden_ritual"),
		"Ціль Скверни відкриває очищення")
	fight.hero.hp = 4
	qa.check(not fight.reward_available("forbidden_ritual"), "Недоступна ціна Ритуалу")
	fight.hero.hp = 12
	fight.cards.append("corruption")
	fight.reward_ids.assign(["forbidden_ritual", "blood_potion", "purification_scroll"])
	fight.phase = DungeonRun.Phase.REWARD
	var visible := View.reward_options(fight)
	qa.check(visible == [{"slot": 0}, {"slot": 1}, {"slot": 2}], "Сліпа пропозиція приховує ID нагород")
	qa.check(fight.command("reward", "forbidden_ritual", fight.revision) and fight.hero.hp == 8
		and "corruption" not in fight.cards, "Ритуал видаляє до двох Скверн за 4 HP")
	var temple := DungeonRun.new()
	temple.start(3, "normal")
	temple.enter_event(Registry.get_event("temple"), true)
	qa.check(temple.hero.hp == 32 and "corruption" not in temple.cards, "Примусова молитва без цілі не списує HP")

static func verify_invalid(qa) -> void:
	var foul := Registry.get_enemy("enemy_bone_hound").duplicate(true)
	foul.actions[2].energy_loss_on_hit = 1
	qa.check(not ContentCheck.enemy_error(foul, 5, true).is_empty(), "Валідатор відхиляє подвійний штраф Наскоку")
	var card := Registry.get_card("lab_injuring_strike").duplicate(true)
	card.effects.status = "muscle_decay"
	qa.check(not ContentCheck.item_error("cards", card, {}, 5, true).is_empty(), "Валідатор відхиляє неправильну сторону стану")
	var guard := Registry.get_enemy("enemy_rotting_guard").duplicate(true)
	guard.actions[3].prepare = {"damage": 4, "status": "flesh_rot"}
	qa.check(not ContentCheck.enemy_error(guard, 5, true).is_empty(), "Валідатор відхиляє змішану підготовку")
