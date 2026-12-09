extends RefCounted

const Markdown := preload("res://tests/balance/ReportMarkdown.gd")

static func read_series(path: String) -> Dictionary:
	var target := path if path.ends_with(".json") else path.path_join("summary.json")
	var file := FileAccess.open(target, FileAccess.READ)
	if file == null:
		return {"error": "Неможливо відкрити " + target}
	var document: Variant = JSON.parse_string(file.get_as_text())
	if not document is Dictionary or not document.get("metadata") is Dictionary or not document.get("groups") is Array:
		return {"error": "Невідомий формат серії " + target}
	for group: Variant in document.groups:
		if not group is Dictionary or not group.has_all(["difficulty", "strategy", "runs", "win_rate"]) \
				or not group.get("distributions") is Dictionary or not group.get("cards") is Array \
				or not group.get("enemies") is Array:
			return {"error": "Некоректна група в серії " + target}
	return document

static func compare(before: Dictionary, after: Dictionary) -> Dictionary:
	var old: Dictionary = before.metadata
	var new: Dictionary = after.metadata
	var warnings := PackedStringArray()
	for field in ["schema", "simulator", "godot", "strategy_versions", "decision_sha256", "limits",
			"seed_first", "seed_last", "seed_count"]:
		if not old.has(field) or not new.has(field) or old[field] != new[field]:
			warnings.append(field)
	var old_groups := index_by(before.groups, ["difficulty", "strategy"])
	var new_groups := index_by(after.groups, ["difficulty", "strategy"])
	var old_ids := old_groups.keys()
	var new_ids := new_groups.keys()
	old_ids.sort()
	new_ids.sort()
	if old_ids != new_ids or old_ids.size() != before.groups.size() or new_ids.size() != after.groups.size() or old_ids.is_empty():
		warnings.append("groups")
	var content := hash_changes(old.get("content_sha256", {}), new.get("content_sha256", {}))
	var rules := hash_changes(old.get("engine_rules_sha256", {}), new.get("engine_rules_sha256", {}))
	var report := {"compatible": warnings.is_empty(), "warnings": warnings, "content_changed": content,
		"diagnostic_thresholds_changed": old.get("thresholds") != new.get("thresholds"),
		"rules_sources_changed": rules, "before_sha": old.get("git_sha", ""), "after_sha": new.get("git_sha", ""), "groups": []}
	if not report.compatible:
		return report
	for key: String in old_ids:
		var a: Dictionary = old_groups[key]
		var b: Dictionary = new_groups[key]
		if a.runs != b.runs or a.runs != old.seed_count:
			report.compatible = false
			report.warnings.append("runs:" + key)
			report.groups.clear()
			break
		report.groups.append({
			"difficulty": a.difficulty, "strategy": a.strategy, "before_n": a.runs, "after_n": b.runs,
			"win_rate": delta(a.win_rate, b.win_rate), "combat_hp_loss": delta(a.distributions.combat_hp_loss.mean, b.distributions.combat_hp_loss.mean),
			"rounds": delta(a.distributions.rounds.mean, b.distributions.rounds.mean),
			"blight": delta(a.distributions.corruption.mean, b.distributions.corruption.mean),
			"boss_blight": delta(a.distributions.boss_blight.mean, b.distributions.boss_blight.mean),
			"cards": compare_rows(a.cards, b.cards, ["damage_per_energy", "block_per_energy", "play_rate"], "played"),
			"enemies": compare_rows(a.enemies, b.enemies, ["loss_rate", "duration.mean", "hp_delta.mean"], "encounters"),
		})
	return report

static func compare_rows(before: Array, after: Array, fields: Array, sample: String) -> Array:
	var old := index_by(before, ["id"])
	var new := index_by(after, ["id"])
	var rows := []
	var ids := old.keys()
	for id: String in new:
		if id not in old:
			ids.append(id)
	ids.sort()
	for id: String in ids:
		var a: Dictionary = old.get(id, {})
		var b: Dictionary = new.get(id, {})
		var row := {"id": id, "before_n": a.get(sample, 0), "after_n": b.get(sample, 0)}
		for field: String in fields:
			row[field] = delta(field_value(a, field), field_value(b, field))
		rows.append(row)
	return rows

static func field_value(row: Dictionary, key: String) -> Variant:
	var segments := key.split(".")
	if segments.size() == 1:
		return row.get(key)
	return row.get(segments[0], {}).get(segments[1])

static func delta(before: Variant, after: Variant) -> Dictionary:
	return {"before": before, "after": after,
		"delta": float(after) - float(before) if before != null and after != null else null}

static func index_by(values: Array, keys: Array) -> Dictionary:
	var result := {}
	for value: Dictionary in values:
		var key := PackedStringArray()
		for name: String in keys:
			key.append(str(value.get(name, "")))
		result["/".join(key)] = value
	return result

static func hash_changes(before: Dictionary, after: Dictionary) -> Array:
	var files := before.keys()
	for file: String in after:
		if file not in before:
			files.append(file)
	files = files.filter(func(file: String) -> bool: return before.get(file) != after.get(file))
	files.sort()
	return files

static func markdown(report: Dictionary) -> String:
	var lines := PackedStringArray(["# Порівняння симуляцій", "",
		"База `%s` → нова версія `%s`." % [report.before_sha, report.after_sha], ""])
	if not report.compatible:
		lines.append("Серії несумісні за такими ознаками — %s." % ", ".join(report.warnings))
		return "\n".join(lines) + "\n"
	lines.append_array([
		"| Складність | Стратегія | Забігів | Δ переможності, в.п. | Δ втрат HP | Δ ходів | Δ Скверни |",
		"| --- | --- | ---: | ---: | ---: | ---: | ---: |",
	])
	for group: Dictionary in report.groups:
		var win: Variant = group.win_rate.delta
		lines.append("| %s | %s | %d | %s | %s | %s | %s |" % [group.difficulty, group.strategy,
			group.before_n, Markdown.number(100.0 * float(win) if win != null else null),
			Markdown.number(group.combat_hp_loss.delta), Markdown.number(group.rounds.delta), Markdown.number(group.blight.delta)])
	lines.append_array(["", "Зміни показників кожної карти й ворога наведено в `comparison.json`.", "",
		"Змінені конфігурації — %s." % (", ".join(report.content_changed) if not report.content_changed.is_empty() else "збігаються"),
		"Змінені джерела ігрового ядра — %s." % (", ".join(report.rules_sources_changed) if not report.rules_sources_changed.is_empty() else "збігаються"), ""])
	return "\n".join(lines)
