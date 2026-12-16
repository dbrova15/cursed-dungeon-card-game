extends "res://tests/balance/v13_1/LabVerification.gd"

func _ready() -> void:
	var level := Registry.get_dungeon("cursed_dungeon")
	check(GameRoot.ready_to_play and Registry.cards_by_id.size() == 20
		and Registry.enemies_by_id.size() == 6 and Registry.rewards_by_id.size() == 21
		and level.reward_positions.size() == 28 and Status.DURATION.size() == 8, "T01 · штатний пакет F")
	for enemy: Dictionary in Registry.enemies_by_id.values():
		check(enemy.actions.size() == 5, "T01 · п’ять намірів · " + str(enemy.id))
	if failures > 0:
		get_tree().quit(1)
		return
	BattleCases.run(self, 5, 0)
	TimedCases.exhaustion(self)
	PreparationCases.damage_and_refresh(self)
	PreparationCases.telemetry(self)
	RewardCases.run(self)
	verify_dice()
	check_all_new_cards()
	check_renamed_cards()
	check_hp_conditions()
	check_whisper_rot_wave()
	check_priest_phase_two()
	check_card_roles()
	check_feedback()
	print("Production F · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func check_all_new_cards() -> void:
	const CARD_VIEW := preload("res://game/ui/BattleCard.gd")
	const HUD_SCRIPT := preload("res://game/ui/HUD.gd")
	const BLIGHT_ART := preload("res://game/assets/art/catacombs/overgrown/corruption.webp")
	const ENEMY_ART := preload("res://game/assets/art/catacombs/card_faces/vow.webp")
	const ART_ROOT := "res://game/assets/art/catacombs/overgrown/"
	var hud := HUD_SCRIPT.new()
	check(CARD_VIEW.V13_HERO_CARD_IDS.size() == 7 and CARD_VIEW.card_art("corruption") == BLIGHT_ART
		and CARD_VIEW.card_art("vow") == ENEMY_ART, "T16 · сім нових карт і дві оригінальні текстури")
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		for id: String in CARD_VIEW.V13_HERO_CARD_IDS:
			check(Registry.get_card(id).card_type == "attack"
				and CARD_VIEW.card_art(id).resource_path == ART_ROOT + id + ".webp"
				and not ContentText.title("card", id).begins_with("card.")
				and not ContentText.field("card", id, "tooltip").begins_with("card.")
				and not ContentText.title("reward", id).begins_with("reward."), "T16 · " + id + " · " + locale)
		for enemy: Dictionary in Registry.enemies_by_id.values():
			for slot: int in [3, 4]:
				var run := fixture(enemy.id, slot, ["defend"])
				var intention := "%s.intent.%s" % [enemy.id, "d" if slot == 3 else "e"]
				check(not ContentText.intent(enemy.id, slot).begins_with("enemy.")
					and run.battle.intent_slot == slot
					and CARD_VIEW.card_art(hud.intent_art_id(run.battle)).resource_path == ART_ROOT + intention + ".webp",
					"T16 · " + intention + " · " + locale)
	hud.free()
	for id: String in ["lab_counterstrike", "lab_decisive_charge"]:
		var trial := fixture(GUARD, 3, [id])
		var result := exchange(trial, [id])
		var effects: Dictionary = Registry.get_card(id).effects
		check(result.attacks[0].damage == int(effects.damage) and result.card_effects[0].block == int(effects.block),
			"T03 · гібрид " + id)

func check_renamed_cards() -> void:
	const TITLES := {
		"lab_break_stance": {"uk": "Таранний удар", "en": "Ramming Strike"},
		"lab_interrupting_strike": {"uk": "Зрив замаху", "en": "Break the Swing"},
	}
	var previous_locale := TranslationServer.get_locale()
	for locale: String in ["uk", "en"]:
		Localization.apply_locale(locale)
		for id: String in TITLES:
			var title: String = TITLES[id][locale]
			check(ContentText.title("card", id) == title and ContentText.title("reward", id) == title,
				"Назва карти й нагороди · " + title + " · " + locale)
	Localization.apply_locale(previous_locale)

func check_hp_conditions() -> void:
	for id: String in ["lab_injuring_strike", "lab_deep_cut", "lab_piercing_strike"]:
		for block_value: int in [3, 4]:
			var trial := fixture(GUARD, 3, [id])
			trial.battle.block = block_value
			var result := exchange(trial, [id])
			check(result.attacks[0].hp_lost == 4 - block_value and result.card_effects[0].status_applied == (block_value == 3),
				"T04 · умова втрати HP · " + id)
	var hound := fixture(HOUND, 2, ["defend"])
	hound.hero.hp = 1
	var fatal := exchange(hound, ["defend"])
	check(hound.phase == DungeonRun.Phase.LOST and fatal.status_events[0].failure == "hero_dead"
		and fatal.pounce_loss == 0, "T05 · Наскок після загибелі")

func check_whisper_rot_wave() -> void:
	var trial := fixture(WHISPER, 2, ["vow", "guarded_step"])
	check(trial.battle.intent.hit_damage == [9], "Хвиля гниття · оголошена шкода 9")
	var blocked := exchange(trial, ["vow", "guarded_step"])
	check(blocked.hero_block_used == 9 and blocked.hero_hp_lost == 0
		and blocked.corruption_gained == 0 and not blocked.corruption_ignored and trial.battle.ignore_corruption,
		"Хвиля гниття · 9 блоку відвертають Скверну і зберігають пасив Шепоту")

	advance_case(trial, 2, ["vow", "defend"])
	var first_hit := exchange(trial, ["vow", "defend"])
	check(first_hit.hero_block_used == 8 and first_hit.hero_hp_lost == 1 and first_hit.corruption_gained == 1
		and first_hit.corruption_ignored and not trial.battle.ignore_corruption,
		"Хвиля гниття · перша втрата HP додає одну Скверну після пасиву Шепоту")

	advance_case(trial, 3, [])
	exchange(trial, [])
	advance_case(trial, 2, ["vow", "defend"])
	var next_hit := exchange(trial, ["vow", "defend"])
	check(next_hit.hero_hp_lost == 1 and next_hit.corruption_gained == 2 and not next_hit.corruption_ignored
		and trial.cards.count("corruption") == 3, "Хвиля гниття · після витрати пасиву втрата HP додає дві Скверни")

func check_priest_phase_two() -> void:
	var trial := DungeonRun.new()
	check(trial.start(71, "hardcore"), "Жрець · забіг Hardcore")
	trial.encounter(PRIEST)
	advance_case(trial, 2, ["strike", "strike", "defend"])
	check(trial.command("keep", [], trial.revision), "Жрець · підтвердження руки")
	var fight := trial.battle
	check(fight.hp == 30 and fight.seal and trial.hero.energy == 3 and fight.intent.hit_damage == [14],
		"Жрець · початкові 30 HP, 3 ЕН героя й Гнів на 14 шкоди")
	fight.hp = 6
	var forecast := BattlePreview.calculate(fight, [0, 1, 2], true)
	var transition := exchange(trial, ["strike", "strike", "defend"])
	check(transition.seal_broken and fight.hp == 11 and forecast.enemy_hp == 11
		and transition.enemy_hp_lost == 6 and transition.attacks[1].immune and transition.attacks[1].hp_lost == 0
		and transition.response.hit_damage == [14] and transition.corruption_gained == 1,
		"Жрець · 11 HP після зламу, невразливість до решти атак і чинний намір")
	check(trial.hero.energy == 0 and fight.next_energy == 1 and forecast.next_turn.energy == 4,
		"Жрець · прогнозує 4 ЕН лише на наступний хід")
	advance_case(trial, 2, ["strike", "defend"])
	check(trial.hero.energy == 4 and not fight.seal_broken_this_round and fight.intent.hit_damage == [18],
		"Жрець · 4 ЕН на старті фази II та Гнів на 18 шкоди")
	var phase_two := exchange(trial, ["strike", "defend"])
	check(fight.hp == 5 and not phase_two.seal_broken and phase_two.corruption_gained == 1,
		"Жрець · у фазі II зазнає шкоди та Гнів додає Скверну")
	advance_case(trial, 4, [])
	check(trial.hero.energy == 3 and fight.intent.hit_damage == [6, 6],
		"Жрець · бонус не повторюється, Подвійне прокляття завдає 2×6")

	var fatal := fixture(PRIEST, 2, ["strike"])
	fatal.battle.hp = 6
	fatal.hero.hp = 14
	var last := exchange(fatal, ["strike"])
	check(last.seal_broken and not last.continues and fatal.phase == DungeonRun.Phase.LOST
		and fatal.battle.next_energy == 0, "Жрець · летальна відповідь завершує бій до нарахування бонусу")

	var previous_locale := TranslationServer.get_locale()
	for locale: String in ["uk", "en"]:
		Localization.apply_locale(locale)
		var detail := RunText.lethal_passive_detail(true, fight.enemy)
		check("11 HP" in detail and "+1" in detail and "{" not in detail,
			"Жрець · HP фази та бонус у підказці · " + locale)
	Localization.apply_locale(previous_locale)

func check_card_roles() -> void:
	for scenario: Array in [
		[["restrained_step"], 0, 0, 0],
		[["restrained_step", "strike"], 0, 1, 1],
		[["strike", "restrained_step"], 1, 1, 1],
		[["strike", "restrained_step", "strike"], 1, 0, 0],
		[["step_back", "restrained_step", "strike"], 1, 0, 2],
	]:
		var sequence: Array = scenario[0]
		var trial := fixture_case(GUARD, 3, sequence)
		var forecast := BattlePreview.calculate(trial.battle, range(sequence.size()))
		var result := exchange_case(trial, sequence)
		var step: Dictionary = result.card_effects[scenario[1]]
		check(step.block == 5 and step.draw == scenario[2] and forecast.next_turn.bonus_draw == scenario[3],
			"Стриманий Крок · порядок, кількість атак і ліміт добору · " + str(sequence))
		advance_case(trial, 3, [])
		check(trial.battle.turn_start.bonus_drawn == scenario[3], "Стриманий Крок · фактичний добір · " + str(sequence))
	var defense := fixture(GUARD, 3, ["guarded_step", "guarded_step"])
	var guarded := exchange(defense, ["guarded_step", "guarded_step"])
	check(guarded.card_effects[0].block == 6 and guarded.card_effects[1].block == 6 and guarded.step_energy == 1,
		"Два Вартові Кроки дають по 6 блоку і разом +1 ЕН")
	for slot in [3, 2, 4]:
		var trial := fixture(GUARD, slot, ["lab_counterstrike"])
		var expected_bonus := 0 if slot == 3 else 3
		var forecast := BattlePreview.calculate(trial.battle, [0])
		var result := exchange(trial, ["lab_counterstrike"])
		var attack: Dictionary = result.attacks[0]
		check(attack.damage == 3 + expected_bonus and attack.vs_attack == expected_bonus
			and result.card_effects[0].block == 3 and forecast.result.attacks[0].damage == attack.damage,
			"Контрудар · підготовка, одиночна атака й багатоударний намір · %d" % slot)

func check_feedback() -> void:
	var trial := DungeonRun.new()
	check(trial.start(71), "T17 · штатний забіг")
	trial.encounter(GUARD)
	advance_case(trial, 4, ["lab_interrupting_strike"])
	trial.command("keep", [], trial.revision)
	var fight := trial.battle
	fight.block = 6
	fight.create_preparation()
	fight.preparation.create({"damage": 4}, fight.round_number)
	check(fight.observe_feedback and not fight.observe_metrics, "T17 · штатний зворотний зв'язок без аналітики")
	var snapshot := fingerprint(fight)
	var empty := BattlePreview.calculate(fight)
	check(trial.command("card", 0, trial.revision), "T17 · підготувати Зрив")
	var interrupted := BattlePreview.calculate(fight)
	check(interrupted.result.response.hit_damage == [4, 4] and empty.result.response.hit_damage == [8, 4]
		and interrupted.result.card_effects[0].disrupted and interrupted.result.card_effects[0].block == 0
		and interrupted.result.attacks[0].damage == 5 and interrupted.result.attacks[0].hp_lost == 0,
		"T17 · Зрив на 5 шкоди знімає підготовку крізь блок і не додає блоку герою")
	check(trial.command("undo", 0, trial.revision) and fingerprint(fight) == snapshot
		and turn_values(BattlePreview.calculate(fight).result) == turn_values(empty.result), "T17 · скасування і відновлення прогнозу")
	check(trial.command("card", 0, trial.revision) and trial.command("end", null, trial.revision), "T17 · підтвердження обміну")
	var actual := fight.turn_history.back() as DungeonBattle.TurnResult
	check(turn_values(actual) == turn_values(interrupted.result) and trial.hero.hp == interrupted.hero_hp,
		"T17 · прогноз HP дорівнює виконанню")
	check(actual.metrics.is_empty() and actual.preparation_events.any(func(event): return event.kind == "disrupted"),
		"T17 · журнал отримує Зрив")
