extends Node

const Config := preload("res://tests/balance/Settings.gd")
const Strategy := preload("res://tests/balance/Strategies.gd")
const Simulation := preload("res://tests/balance/Simulation.gd")
const Aggregate := preload("res://tests/balance/Aggregate.gd")
const Reports := preload("res://tests/balance/Reports.gd")
const Diagnostics := preload("res://tests/balance/Diagnostics.gd")
const Metadata := preload("res://tests/balance/Metadata.gd")
const Compare := preload("res://tests/balance/Compare.gd")
const LabV131 := preload("res://tests/balance/v13_1/LabProfile.gd")
const LabV13 := preload("res://tests/balance/v13/LabProfile.gd")
const Lab := preload("res://tests/balance/v12/LabProfile.gd")

func _ready() -> void:
	var settings := Config.parse(OS.get_cmdline_user_args())
	if settings.has("error"):
		fail(settings.error)
	elif settings.help:
		print("Режими --mode quick|standard|deep, --runs N, --seed-start N, --strategy ID, --difficulty ID, --seed N, --trace, --out DIR, --config JSON, --profile E0|E1|E2|E3a|E3b|E3c|V13-*|V13.1-*, --compare BASE NEW.")
		get_tree().quit()
	elif not settings.compare.is_empty():
		compare_series(settings)
	elif GameRoot.ready_to_play:
		export_series(settings)
	else:
		fail(Registry.error)

func export_series(settings: Dictionary) -> void:
	var configuration := Config.load_config(settings.config)
	if configuration.has("error"):
		fail(configuration.error)
		return
	var production: bool = settings.profile == "production"
	var v131: bool = production or settings.profile.begins_with(LabV131.PREFIX)
	var v13: bool = v131 or settings.profile.begins_with(LabV13.PREFIX)
	var profile := production_profile() if production else {}
	if not production and preload("res://tests/fixtures/HistoricalV11.gd").install():
		profile = activate_profile(settings.profile, v13, v131)
	if profile.is_empty() or profile.has("error"):
		fail(profile.get("error", "Профіль не вдалося завантажити."))
		return
	configuration.balance_profile = profile
	configuration.v13 = v13
	if v13:
		configuration.limits.v13 = true
	if v131:
		configuration.limits.v131 = true
	var destination := directory(settings.out, "experiment")
	var output := Reports.new(destination, v13, v131)
	var open_error := output.open()
	if open_error != OK:
		fail("Каталог звіту недоступний або вже містить файли · %s · %s" % [destination, error_string(open_error)])
		return
	var trace: FileAccess
	if settings.trace:
		trace = FileAccess.open(destination.path_join("trace.jsonl"), FileAccess.WRITE)
		if trace == null:
			fail("Не вдалося відкрити trace.jsonl")
			return
	var groups: Array[Dictionary] = []
	var started := Time.get_ticks_msec()
	var difficulties: Array = ContentCheck.PROFILES if settings.difficulty == "" else [settings.difficulty]
	var strategies: Array = Strategy.IDS if settings.strategy == "" else [settings.strategy]
	var rejected := 0
	for mode: String in difficulties:
		for style: String in strategies:
			var group := simulate_group(settings, configuration.limits, output, trace, mode, style)
			if group.is_empty():
				fail("Симулятор не зміг запустити забіг.")
				return
			groups.append(group)
			output.write_group(group)
			for item: Dictionary in group.interruptions:
				rejected += int(str(item.reason).begins_with("rejected:"))
			print("Баланс · %s · %s · %d/%d перемог · %d перервано · %.2f с" % [
				mode, style, group.won, group.runs, group.interrupted, group.elapsed_seconds])
	if trace != null:
		trace.flush()
		if trace.get_error() != OK:
			fail("Не вдалося завершити запис trace.jsonl.")
			return
	var report := {"metadata": Metadata.collect(settings, configuration, Time.get_ticks_msec() - started),
		"groups": groups, "diagnostics": Diagnostics.analyze(groups, configuration.diagnostics)}
	var export_error := output.finish(report)
	if export_error != OK:
		fail("Не вдалося зберегти звіт · " + error_string(export_error))
		return
	print("Звіт · " + destination)
	get_tree().quit(int(rejected > 0))

func simulate_group(settings: Dictionary, limits: Dictionary, output: Reports, trace: FileAccess, mode: String, style: String) -> Dictionary:
	var started := Time.get_ticks_msec()
	var aggregate := Aggregate.new(mode, style, limits.get("v13", false), limits.get("v131", false))
	for offset in int(settings.runs):
		var trial := Simulation.new().play(int(settings.seed_start) + offset, mode, style, limits, trace)
		if trial.is_empty():
			return {}
		aggregate.add(trial)
		output.write_run(trial.run)
	var group := aggregate.summarize()
	group.elapsed_seconds = float(Time.get_ticks_msec() - started) / 1000.0
	return group

func compare_series(settings: Dictionary) -> void:
	var before := Compare.read_series(settings.compare[0])
	var after := Compare.read_series(settings.compare[1])
	if before.has("error") or after.has("error"):
		fail(before.get("error", after.get("error", "")))
		return
	var report := Compare.compare(before, after)
	var destination := directory(settings.out, "comparison")
	var status := Reports.prepare(destination)
	if status == OK:
		status = Reports.write_text(destination.path_join("comparison.json"), JSON.stringify(report, "  ") + "\n")
	if status == OK:
		status = Reports.write_text(destination.path_join("comparison.md"), Compare.markdown(report))
	if status != OK:
		fail("Не вдалося зберегти порівняння · " + error_string(status))
		return
	print("Порівняння · %s · %s" % [destination, "сумісні серії" if report.compatible else "несумісні серії"])
	get_tree().quit(0 if report.compatible else 2)

func directory(requested: String, prefix: String) -> String:
	if requested.is_absolute_path():
		return ProjectSettings.globalize_path(requested)
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	var relative := requested if not requested.is_empty() else "build/balance/%s-%s-%d" % [prefix, stamp, OS.get_process_id()]
	return ProjectSettings.globalize_path("res://" + relative)

func fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)


func production_profile() -> Dictionary:
	var level := Registry.get_dungeon("cursed_dungeon")
	var numeric_pack := {"cards": Registry.cards_by_id, "enemies": Registry.enemies_by_id,
		"rewards": Registry.rewards_by_id, "level": level}
	return {"id": "production", "effective_sha256": JSON.stringify(numeric_pack, "", true).sha256_text(),
		"reward_count": Registry.rewards_by_id.size(), "reward_positions": level.reward_positions.size(),
		"status_tuning": level.status_tuning}

func activate_profile(id: String, v13: bool, v131: bool) -> Dictionary:
	if v131:
		return LabV131.new().activate(id)
	return LabV13.new().activate(id) if v13 else Lab.new().activate(id)
