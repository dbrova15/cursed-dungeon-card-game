extends "res://tests/balance/v12/LabVerification.gd"

const LabV13 := preload("res://tests/balance/v13/LabProfile.gd")
const TimedCases := preload("res://tests/balance/v13/TimedCases.gd")
const PreparationCases := preload("res://tests/balance/v13/PreparationCases.gd")
const ProfileCases := preload("res://tests/balance/v13/ProfileCases.gd")
const HOUND := "enemy_bone_hound"
const Status := preload("res://game/battle/BattleStatuses.gd")

var experimental: LabV13

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	lab = Lab.new()
	experimental = LabV13.new()
	ProfileCases.run(self)
	activate("F", 21)
	verify_dice()
	TimedCases.run(self)
	PreparationCases.run(self)
	activate("N5", 16)
	TimedCases.exhaustion(self)
	activate("N1b", 16)
	var blocked := fixture(SLAVE, 4, ["defend", "defend"])
	exchange(blocked, ["defend", "defend"])
	check(blocked.battle.statuses.next_count(Status.BONE_WEAKNESS) == 0, "N1b · блок стримує неміч")
	activate("N1a", 16)
	var unblocked := fixture(SLAVE, 4, ["defend", "defend"])
	exchange(unblocked, ["defend", "defend"])
	check(unblocked.battle.statuses.next_count(Status.BONE_WEAKNESS) == 2, "N1a · блок пропускає неміч")
	print("Лабораторія v13 · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func activate(id: String, count: int) -> Dictionary:
	var data := experimental.activate("V13-" + id)
	check(not data.has("error") and data.get("reward_count") == count, "Профіль " + id + " · " + str(data))
	return data

func exchange(run: DungeonRun, sequence: Array[String]) -> DungeonBattle.TurnResult:
	var battle := run.battle
	var remaining := battle.deck.hand.duplicate()
	var order: Array = []
	for id: String in sequence:
		var slot := remaining.find(id)
		order.append(slot)
		remaining[slot] = ""
	var saved := fingerprint(battle)
	var forecast := BattlePreview.calculate(battle, order)
	check(saved == fingerprint(battle), "Прогноз зберігає колоду, бойовий стан і RNG")
	for id: String in sequence:
		check(run.command("card", battle.deck.hand.find(id), run.revision), "Доступна команда " + id)
	check(run.command("end", null, run.revision), "Підтвердження обміну")
	var actual := battle.turn_history.back() as DungeonBattle.TurnResult
	var predicted := forecast.result as DungeonBattle.TurnResult
	var key_values := turn_values(actual)
	check(key_values == turn_values(predicted), "Прогноз збігається з виконанням · " + str(sequence))
	if forecast.has("statuses"):
		check(forecast.statuses == battle.status_state() and forecast.preparation == battle.prepared_bonus(),
			"Прогнозує активні й відкладені стани та підготовку")
	if actual.continues:
		check(int(forecast.next_turn.energy) == battle.energy_for_turn(battle.round_number + 1), "Прогнозує наступну ЕН")
	return actual

func fingerprint(battle: DungeonBattle) -> String:
	return JSON.stringify([battle.hp, battle.player.hp, battle.block, battle.player.block, battle.player.energy,
		battle.deck.hand, battle.deck.draw_pile, battle.deck.discard_pile, battle.collection, battle.prepared,
		battle.rng.state, battle.intent, battle.status_state(), battle.prepared_bonus(), battle.seal,
		battle.seal_broken_this_round, battle.first_hit_reduction, battle.next_energy, battle.next_draw])

func turn_values(result: DungeonBattle.TurnResult) -> Array:
	return [result.enemy_hp_lost, result.hero_hp_lost, result.enemy_block_used, result.enemy_block_gained,
		result.hero_block_used, result.hero_block_broken, result.hero_block_carried, result.corruption_gained,
		result.continues, result.seal_broken, result.periodic_hero_hp, result.periodic_enemy_hp, result.response]

func seed_status(battle: DungeonBattle, id: String, ticks := -1) -> void:
	battle.create_statuses()
	battle.statuses.apply(id, "test")
	battle.statuses.begin_exchange()
	if ticks > 0:
		battle.statuses.active[id].remaining = ticks

func fixture_case(enemy: String, slot: int, hand := [], mark := false) -> DungeonRun:
	var cards: Array[String] = []
	cards.assign(hand)
	return fixture(enemy, slot, cards, mark)

func advance_case(run: DungeonRun, slot: int, hand: Array) -> void:
	var cards: Array[String] = []
	cards.assign(hand)
	advance(run, slot, cards)

func exchange_case(run: DungeonRun, sequence: Array) -> DungeonBattle.TurnResult:
	var cards: Array[String] = []
	cards.assign(sequence)
	return exchange(run, cards)
