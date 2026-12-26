extends Node

const Generator := preload("res://game/run/maze/MazeGenerator.gd")
const Profile := preload("res://game/run/maze/MazeProfile.gd")
const Validator := preload("res://game/run/maze/MazeValidator.gd")

const DEFAULT_COUNT := 1000

func _ready() -> void:
	var rules := Registry.get_dungeon("cursed_dungeon")
	var profile_error := Profile.validate(rules, Registry.enemies_by_id, Registry.events_by_id)
	if not profile_error.is_empty():
		fail(profile_error)
		return
	var config: Dictionary = rules.maze
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--seed" and args[1].is_valid_int() and str(args[1].to_int()) == args[1]:
		var seed_value := args[1].to_int()
		var result := Generator.generate(config, seed_value, true)
		if not result.error.is_empty():
			fail(result.error)
			return
		print("seed=%d · version=%d · attempts=%d · fallback=%s · metrics=%s · rejected=%s" %
			[seed_value, config.generator_version, result.attempts, result.fallback, result.metrics, result.rejected])
		print(Generator.fingerprint(result.level))
		get_tree().quit()
		return
	if not args.is_empty() and (args.size() != 2 or args[0] != "--count" or not args[1].is_valid_int() or args[1].to_int() < 1):
		fail("Використання: --seed <int64> або --count <кількість>")
		return
	var count := DEFAULT_COUNT if args.is_empty() else args[1].to_int()
	if verify_series(config, count, true) and verify_series(config, count, false) and verify_failures(config):
		print("Генерація лабіринту · %d seed на профіль · помилок 0" % count)
		get_tree().quit()

func verify_series(config: Dictionary, count: int, risky: bool) -> bool:
	var topologies := {}
	var plans := {}
	var rejected := {}
	var fallbacks := 0
	var attempts := 0
	var extremes := {}
	for seed_value in count:
		var result := Generator.generate(config, seed_value, risky)
		if not result.error.is_empty() or not Validator.validate(result.level, config, risky).error.is_empty():
			return fail("Невалідний результат для seed %d" % seed_value)
		var signature := Generator.fingerprint(result.level)
		if seed_value % 47 == 0:
			var repeat := Generator.generate(config, seed_value, risky)
			if not repeat.error.is_empty() or signature != Generator.fingerprint(repeat.level) \
					or result.attempts != repeat.attempts or result.encounter_seed != repeat.encounter_seed:
				return fail("Невідтворюваний результат для seed %d" % seed_value)
		topologies[Generator.fingerprint(result.level, false)] = true
		plans[signature] = true
		fallbacks += int(result.fallback)
		attempts += int(result.attempts)
		for reason: String in result.rejected:
			rejected[reason] = int(rejected.get(reason, 0)) + int(result.rejected[reason])
		for metric: String in result.metrics:
			var value: int = result.metrics[metric]
			var span: Array = extremes.get(metric, [value, value])
			extremes[metric] = [mini(span[0], value), maxi(span[1], value)]
	var share := float(fallbacks) / count
	print("Ризик=%s · seed=%d · топології=%d · плани=%d · спроби=%d · fallback=%d (%.2f%%) · метрики=%s · відмови=%s"
		% [risky, count, topologies.size(), plans.size(), attempts, fallbacks, share * 100, extremes, rejected])
	if count >= DEFAULT_COUNT and (topologies.size() < 2 or share >= 0.01):
		return fail("Недостатня різноманітність топологій або завелика частка резерву")
	return true

func verify_failures(config: Dictionary) -> bool:
	var limited := config.duplicate(true)
	limited.max_generation_attempts = 1
	for seed_value in 32:
		var result := Generator.generate(limited, seed_value, true)
		if result.error != "" or result.attempts != 1:
			return fail("Порушення бюджету спроб або резерв не пройшов валідацію")
		if result.fallback:
			limited.room_count_max = 17
			limited.min_junctions = 15
			var incompatible := Generator.generate(limited, seed_value, true)
			if incompatible.error != "fallback.room_count" or incompatible.attempts != 1 or incompatible.has("level"):
				return fail("Невалідний резерв прийнято")
			return true
	return fail("Контрольований перехід на резерв не відтворився")

func fail(error: String) -> bool:
	push_error(error)
	get_tree().quit(1)
	return false
