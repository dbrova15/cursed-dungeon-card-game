extends RefCounted

const Settings := preload("res://tests/balance/Settings.gd")
const Strategy := preload("res://tests/balance/Strategies.gd")

static func collect(cfg: Dictionary, configuration: Dictionary, elapsed_ms: int) -> Dictionary:
	var policy_files := hashes("res://tests/balance", ".gd")
	var model_files := {}
	for directory in ["game/battle", "game/run", "game/state", "game/factories", "game/bootstrap/Autoloads"]:
		model_files.merge(hashes("res://" + directory, ".gd"), true)
	var git_root := OS.get_environment("CURSED_BALANCE_GIT_ROOT")
	if git_root.is_empty():
		git_root = ProjectSettings.globalize_path("res://")
	var v13: bool = configuration.get("v13", false)
	var v131: bool = configuration.limits.get("v131", false)
	var version := "1.0.0-v13.1-lab" if v131 else "1.0.0-v13-lab" if v13 else Settings.VERSION
	return {
		"schema": 4 if v131 else 3 if v13 else Settings.SCHEMA, "simulator": version,
		"strategy_versions": Strategy.V13_VERSIONS if v13 else Strategy.VERSIONS,
		"date_utc": Time.get_datetime_string_from_system(true) + "Z", "balance_profile": configuration.balance_profile,
		"git_sha": git_value(git_root, ["rev-parse", "HEAD"]),
		"git_analytics_dirty": git_value(git_root, ["status", "--porcelain", "--", "game/battle", "game/run",
			"game/data", "game/state", "game/factories", "tests/balance"]),
		"godot": Engine.get_version_info().string,
		"content_sha256": hashes("res://game/data", ".json"),
		"engine_rules_sha256": model_files, "simulator_sha256": policy_files,
		"decision_sha256": {"strategy": FileAccess.get_sha256("res://tests/balance/Strategies.gd"),
			"search": FileAccess.get_sha256("res://tests/balance/TurnSearch.gd"),
			"view": FileAccess.get_sha256("res://tests/balance/DecisionView.gd"),
			"simulation": FileAccess.get_sha256("res://tests/balance/Simulation.gd")},
		"seed_count": cfg.runs, "seed_first": str(cfg.seed_start),
		"seed_last": str(int(cfg.seed_start) + (int(cfg.runs) - 1)),
		"parameters": cfg.duplicate(), "limits": configuration.limits, "thresholds": configuration.diagnostics,
		"elapsed_seconds": float(elapsed_ms) / 1000.0,
	}

static func git_value(directory: String, args: Array) -> String:
	var stdout: Array = []
	var code := OS.execute("git", PackedStringArray(["-C", directory] + args), stdout)
	return str(stdout.front()).strip_edges() if code == 0 and not stdout.is_empty() else ""

static func hashes(directory: String, extension: String) -> Dictionary:
	var found := {}
	for file: String in DirAccess.get_files_at(directory):
		if file.ends_with(extension):
			var path := directory.path_join(file)
			found[path.trim_prefix("res://")] = FileAccess.get_sha256(path)
	for subdir: String in DirAccess.get_directories_at(directory):
		found.merge(hashes(directory.path_join(subdir), extension))
	return found
