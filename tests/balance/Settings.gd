extends RefCounted

const Strategy := preload("res://tests/balance/Strategies.gd")
const VERSION := "1.0.0-v12-lab"
const SCHEMA := 2
const MODES := {"quick": 20, "standard": 100, "deep": 1000}
const LIMITS := {"command_limit": 800, "tactical_budget": 128, "tactical_width": 24, "regular_budget": 48, "regular_width": 7}
const DIAGNOSTICS := {
	"minimum_sample": 30, "combination_minimum": 15, "top_combinations": 12,
	"rare_play_rate": 0.12, "high_damage_per_energy": 8.0, "high_block_per_energy": 7.5,
	"dominant_finish_rate": 0.35, "low_oath_rate": 0.10, "strategy_gap": 0.20,
	"long_mean_fight": 9.0, "loss_concentration": 0.75, "high_boss_blight": 0.28,
	"low_outcome_benefit": 0.12, "small_difficulty_gap": 0.05,
}

static func parse(args: PackedStringArray) -> Dictionary:
	var value_keys := ["--mode", "--runs", "--seed-start", "--strategy", "--difficulty", "--out", "--seed", "--config", "--profile"]
	var cfg := {"mode": "quick", "seed_start": 0, "runs": 0, "seed": "",
		"strategy": "", "difficulty": "", "out": "", "config": "", "profile": "production", "compare": [], "trace": false, "help": false}
	var seen := {}
	var index := 0
	while index < args.size():
		var flag := args[index]
		if flag in seen:
			return {"error": "Повторний параметр " + flag}
		seen[flag] = true
		index += 1
		match flag:
			"--help":
				cfg.help = true
			"--trace":
				cfg.trace = true
			"--compare":
				if index + 1 >= args.size():
					return {"error": "Потрібні два каталоги для --compare."}
				cfg.compare = [args[index], args[index + 1]]
				index += 2
			_:
				if flag not in value_keys or index >= args.size():
					return {"error": "Невідомий параметр або відсутнє значення " + flag}
				var value := args[index]
				var key := flag.trim_prefix("--").replace("-", "_")
				if key in ["runs", "seed_start", "seed"]:
					var number: Variant = read_int(value)
					if number == null or (key == "runs" and int(number) <= 0):
						return {"error": "Некоректне ціле число для " + flag}
					value = str(number)
				cfg[key] = value
				index += 1
	return validate(cfg, seen)

static func validate(cfg: Dictionary, seen: Dictionary) -> Dictionary:
	if cfg.help:
		return cfg
	if not cfg.compare.is_empty():
		for flag: String in seen:
			if flag not in ["--compare", "--out"]:
				return {"error": "У режимі --compare доступний лише параметр --out."}
		return cfg
	if not MODES.has(cfg.mode):
		return {"error": "Невідомий режим " + str(cfg.mode)}
	if cfg.strategy != "" and cfg.strategy not in Strategy.IDS:
		return {"error": "Невідома стратегія " + str(cfg.strategy)}
	if cfg.difficulty != "" and cfg.difficulty not in ContentCheck.PROFILES:
		return {"error": "Невідома складність " + str(cfg.difficulty)}
	cfg.runs = int(cfg.runs) if int(cfg.runs) > 0 else MODES[cfg.mode]
	cfg.seed_start = int(cfg.seed_start)
	if cfg.seed != "":
		if seen.has("--runs") or seen.has("--seed-start"):
			return {"error": "--seed задає один забіг замість --runs і --seed-start."}
		cfg.runs = 1
		cfg.seed_start = int(cfg.seed)
	if cfg.seed_start > 9223372036854775807 - (cfg.runs - 1):
		return {"error": "Діапазон seed виходить за межі int64."}
	if cfg.trace and (cfg.runs != 1 or cfg.strategy == "" or cfg.difficulty == ""):
		return {"error": "--trace потребує одного seed, стратегії та складності."}
	return cfg

static func read_int(value: String) -> Variant:
	if not value.is_valid_int():
		return null
	var sign := "-" if value.begins_with("-") else ""
	var digits := value.trim_prefix("-").trim_prefix("+").lstrip("0")
	var normal := "0" if digits.is_empty() else sign + digits
	return int(value) if str(int(value)) == normal else null

static func load_config(path: String) -> Dictionary:
	var limits := LIMITS.duplicate()
	var diagnostics := DIAGNOSTICS.duplicate()
	if path == "":
		return {"limits": limits, "diagnostics": diagnostics}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": "Неможливо відкрити конфігурацію " + path}
	var custom: Variant = JSON.parse_string(file.get_as_text())
	if not custom is Dictionary:
		return {"error": "Конфігурація має бути JSON-об’єктом."}
	for section: String in custom:
		if section not in ["limits", "diagnostics"] or not custom[section] is Dictionary:
			return {"error": "Невідомий розділ конфігурації " + section}
		var target := limits if section == "limits" else diagnostics
		for name: String in custom[section]:
			var value: Variant = custom[section][name]
			if not target.has(name) or not (value is int or value is float) or not is_finite(float(value)) or float(value) < 0.0:
				return {"error": "Некоректний параметр конфігурації " + name}
			if target[name] is int:
				if float(value) != floorf(value) or float(value) < 1.0 or float(value) > 1000000.0:
					return {"error": "Очікується додатне ціле число для " + name}
				value = int(value)
			target[name] = value
	return {"limits": limits, "diagnostics": diagnostics}
