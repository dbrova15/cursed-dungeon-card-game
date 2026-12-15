extends RefCounted

const V131 := preload("res://tests/balance/v13_1/Measurements.gd")
const GroupEffects := preload("res://tests/balance/v13/GroupEffects.gd")
const Aggregates := preload("res://tests/balance/Aggregate.gd")
const Markdown := preload("res://tests/balance/ReportMarkdown.gd")
const EncounterStats := preload("res://tests/balance/EncounterStats.gd")
const FIELDS := {
	"runs": ["seed", "status", "reason", "phase", "room", "cleared_rooms", "hp", "deck_size", "corruption",
		"boss_reached", "boss_blight", "boss_hp", "route_sha256", "rounds", "escapes", "rewards", "combat_hp_loss", "mulligan_free",
		"mulligan_paid", "mulligan_hp", "forecasts", "limited_turns"],
	"cards": ["id", "name", "type", "cost"] + Aggregates.CARD_FIELDS + ["play_rate", "mean_energy", "mean_hp_damage",
		"mean_block", "damage_per_energy", "block_per_energy", "conditional_rate"],
	"combinations": ["kind", "id"] + Aggregates.COMBO_FIELDS + ["finish_rate"],
	"enemies": ["id", "name", "boss", "encounters", "won", "lost", "escaped", "interrupted", "loss_rate",
		"duration", "hp_before", "hp_after", "hp_delta", "hero_damage", "hero_block", "enemy_blight", "actions",
		"abilities", "phase_ii_reached", "phase_ii_reach_rate", "phase_ii_won", "phase_ii_win_rate", "double_death",
		"phase_i_losses", "phase_ii_losses", "transition_hp", "phase_i_turns", "phase_ii_turns"] + EncounterStats.LAB_FIELDS,
	"events": ["id", "name", "choice", "appearances", "risky", "taken", "forced", "voluntary", "unavailable",
		"unavailable_rate", "reasons", "take_rate", "fallback", "hp_cost", "healing", "gained_blight", "removed_blight",
		"cards_removed", "modifiers", "outcome_won", "outcome_lost", "outcome_interrupted", "benefit_rate"],
	"rewards": ["id", "name", "type", "tier", "offer_windows", "available", "offered", "taken", "available_rate",
		"offer_rate", "take_rate", "healing", "hp_cost", "cards_removed", "gained_blight", "removed_blight",
		"later_card_plays", "passive_uses", "runs_with_reward", "runs_won", "runs_lost", "runs_interrupted", "benefit_per_award"],
	"corruption": ["source", "id", "gained", "removed", "hp", "appearances", "replaced", "copies", "share"],
	"oath": Aggregates.OATH_FIELDS + ["activation_rate", "mean_carry", "with_guarded_step_rate"],
}
const TEXT_FIELDS := ["seed", "status", "reason", "phase", "id", "name", "type", "kind", "choice", "tier", "source"]
const STRUCTURED_FIELDS := ["duration", "hp_before", "hp_after", "hp_delta", "actions", "abilities", "transition_hp",
	"phase_i_turns", "phase_ii_turns", "reasons", "cards_removed", "modifiers", "copies", "share"]

var directory: String
var outputs: Dictionary = {}
var fields: Dictionary

func _init(path: String, v13 := false, v131 := false) -> void:
	directory = path
	fields = FIELDS.duplicate()
	if v13:
		fields.runs = FIELDS.runs + GroupEffects.RUN_FIELDS
		fields.cards = FIELDS.cards + GroupEffects.CARD_FIELDS
		fields.statuses = GroupEffects.STATUS_FIELDS
		fields.preparation = GroupEffects.PREPARATION_FIELDS
	if v131:
		fields.merge(V131.FIELDS)

func open() -> Error:
	var result := prepare(directory)
	if result != OK:
		return result
	for id: String in fields:
		var file := FileAccess.open(directory.path_join(id + ".csv"), FileAccess.WRITE)
		if file == null:
			return FileAccess.get_open_error()
		outputs[id] = file
		file.store_csv_line(PackedStringArray(["difficulty", "strategy"] + fields[id]))
	return OK

static func prepare(path: String) -> Error:
	if DirAccess.dir_exists_absolute(path) and not (
			DirAccess.get_files_at(path).is_empty() and DirAccess.get_directories_at(path).is_empty()):
		return ERR_ALREADY_EXISTS
	return DirAccess.make_dir_recursive_absolute(path)

func write_run(row: Dictionary) -> void:
	write_row("runs", row, row)

func write_group(group: Dictionary) -> void:
	for table in ["cards", "enemies", "events", "rewards", "corruption"]:
		for row: Dictionary in group[table]:
			write_row(table, row, group)
	for table: String in V131.FIELDS:
		if fields.has(table):
			for row: Dictionary in group[table]:
				write_row(table, row, group)
	for row: Dictionary in group.combinations:
		write_row("combinations", {"kind": "exact"}.merged(row), group)
	for row: Dictionary in group.control_combinations:
		write_row("combinations", {"kind": "pattern"}.merged(row), group)
	write_row("oath", group.oath, group)
	if fields.has("statuses"):
		for table in ["statuses", "preparation"]:
			for row: Dictionary in group[table]:
				write_row(table, row, group)

func write_row(table: String, data: Dictionary, group: Dictionary) -> void:
	var line := PackedStringArray([group.difficulty, group.strategy])
	for key: String in fields[table]:
		var value: Variant = data.get(key, default_value(key))
		if value is Array or value is Dictionary:
			line.append(JSON.stringify(value))
		else:
			line.append("" if value == null else str(value))
	outputs[table].store_csv_line(line)

func default_value(key: String) -> Variant:
	if key in STRUCTURED_FIELDS or key in TEXT_FIELDS or key.ends_with("_rate") or key.ends_with("_per_award") or key.begins_with("mean_"):
		return null
	return 0

func finish(summary: Dictionary) -> Error:
	for file: FileAccess in outputs.values():
		file.flush()
		var error := file.get_error()
		if error != OK:
			return error
		file.close()
	outputs.clear()
	var result := write_text(directory.path_join("summary.json"), JSON.stringify(summary, "  ", true) + "\n")
	if result != OK:
		return result
	return write_text(directory.path_join("summary.md"), Markdown.summary(summary))

static func write_text(path: String, value: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(value)
	file.flush()
	return file.get_error()
