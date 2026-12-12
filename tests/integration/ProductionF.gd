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
	BattleCases.run(self)
	TimedCases.exhaustion(self)
	PreparationCases.damage_and_refresh(self)
	PreparationCases.telemetry(self)
	RewardCases.run(self)
	verify_dice()
	check_all_new_cards()
	check_renamed_cards()
	check_hp_conditions()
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
	for id: String in ["lab_counterstrike", "lab_decisive_charge", "lab_interrupting_strike"]:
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
		and interrupted.result.card_effects[0].disrupted, "T17 · скоригована мультиатака")
	check(trial.command("undo", 0, trial.revision) and fingerprint(fight) == snapshot
		and turn_values(BattlePreview.calculate(fight).result) == turn_values(empty.result), "T17 · скасування і відновлення прогнозу")
	check(trial.command("card", 0, trial.revision) and trial.command("end", null, trial.revision), "T17 · підтвердження обміну")
	var actual := fight.turn_history.back() as DungeonBattle.TurnResult
	check(turn_values(actual) == turn_values(interrupted.result) and trial.hero.hp == interrupted.hero_hp,
		"T17 · прогноз HP дорівнює виконанню")
	check(actual.metrics.is_empty() and actual.preparation_events.any(func(event): return event.kind == "disrupted"),
		"T17 · журнал отримує Зрив")
