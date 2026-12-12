extends "res://tests/balance/v13/LabVerification.gd"

const LabV131 := preload("res://tests/balance/v13_1/LabProfile.gd")
const BattleCases := preload("res://tests/balance/v13_1/BattleCases.gd")
const RewardCases := preload("res://tests/balance/v13_1/RewardCases.gd")

func _ready() -> void:
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	experimental = LabV13.new()
	var lab131 := LabV131.new()
	var prior := experimental.activate("V13-F")
	for id: String in ["B0"] + LabV131.EXPERIMENTS + ["F"]:
		var result := lab131.activate("V13.1-" + id)
		check(not result.has("error"), "Профіль v13.1 · " + id)
		if result.has("error"):
			continue
		var weighted := id in ["E8", "F"]
		check(result.reward_count == 21 and result.reward_positions == (28 if weighted else 21), "Пул профілю · " + id)
		var count := 0 if id == "B0" else 8 if id == "F" else 1
		check(result.changes.size() == count and result.profile_parameters.size() == count, "Незалежність профілю · " + id)
		if id == "B0":
			check(result.effective_sha256 == prior.effective_sha256, "B0 має ефективний хеш V13-F")
			BattleCases.baseline(self)
		var run := DungeonRun.new()
		check(run.start(5, "normal") and run.cards.size() == 14 and run.cards.count("lunge") == 2
			and run.hero.hp == 32 and run.route.size() == 8, "Успадкована основа · " + id)
	BattleCases.run(self)
	PreparationCases.telemetry(self)
	RewardCases.run(self)
	print("Лабораторія v13.1 · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))
