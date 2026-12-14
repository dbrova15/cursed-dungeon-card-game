extends RefCounted

const DIAGNOSTIC_NAMES := {
	"rare_play_rate": "Рідкісний розіграш", "high_damage_per_energy": "Висока шкода на енергію",
	"high_block_per_energy": "Високий блок на енергію", "dominant_finish_rate": "Часте завершення бою комбінацією",
	"low_oath_rate": "Рідкісна активація Клятви", "strategy_gap": "Перевага над Balanced",
	"long_mean_fight": "Довгий бій", "loss_concentration": "Концентрація поразок",
	"high_boss_blight": "Висока частка Скверни перед босом",
	"low_outcome_benefit": "Мала виміряна користь", "small_difficulty_gap": "Мала різниця складності",
}

static func summary(report: Dictionary) -> String:
	var meta: Dictionary = report.metadata
	var lines := PackedStringArray([
		"# Аналіз балансу Cursed Dungeon", "",
		"Версія гри `%s`, Godot `%s`, симулятор `%s`." % [meta.git_sha, meta.godot, meta.simulator],
		"Seed **%s–%s**, по %d на групу. Час симуляції **%.2f с**." % [
			meta.seed_first, meta.seed_last, int(meta.seed_count), float(meta.elapsed_seconds)], "",
		"## Стратегії та складність", "",
		"| Складність | Стратегія | Забігів | Перемоги | Поразки | Перервано | Переможність та 95% ДІ | Ходів у середньому | Дійшли до боса | Перемоги серед завершених біля боса |",
		"| --- | --- | ---: | ---: | ---: | ---: | --- | ---: | ---: | ---: |",
	])
	for group: Dictionary in report.groups:
		var interval: Variant = group.win_ci95
		var ci := (" [%s–%s]" % [percent(interval[0]), percent(interval[1])]) if interval != null else ""
		lines.append("| %s | %s | %d | %d | %d | %d | %s%s | %s | %s | %s |" % [
			group.difficulty, group.strategy, group.runs, group.won, group.lost, group.interrupted,
			percent(group.win_rate), ci, number(group.distributions.rounds.mean),
			percent(group.boss_reach_rate), percent(group.boss_win_rate)])
	lines.append_array(["", "## Карти, комбінації та вороги за групами", ""])
	for group: Dictionary in report.groups:
		describe_group(lines, group, meta.thresholds)
	if int(meta.schema) >= 3:
		describe_effects(lines, report.groups)
	lines.append_array(["## Гіпотези для плейтесту", ""])
	describe_diagnostics(lines, report.diagnostics)
	lines.append_array(["", "## Межі вимірювання", "",
		"- Політики є відтворюваними евристиками. Tactical прогнозує поточний обмін і ресурси наступного ходу в межах бюджету пошуку.",
		"- Три закриті нагороди обираються за позицією. Застосування нагород і контрольні комбінації з малою вибіркою потребують плейтесту.",
		"- Переможність має знаменник завершених симуляцій. Перервані забіги залишаються у звітах зі своїми причинами.",
		"- Спільний блок і частина бонусів добору мають межі атрибуції. Зв’язок кількості Скверни з перемогами є кореляцією.",
		"- Ефективність на енергію для нульової вартості пропущена. Для карт із нульовою ціною доступні абсолютні підсумки.",
		"- Машинозчитувані таблиці містять усі групи, розподіли, події, винагороди та спостережені порядки карт.", "",
	])
	return "\n".join(lines)

static func describe_group(lines: PackedStringArray, group: Dictionary, limits: Dictionary) -> void:
	lines.append_array(["### %s · %s" % [group.difficulty, group.strategy], ""])
	var damage := ranked_cards(group.cards, "damage_per_energy", int(limits.minimum_sample))
	var block := ranked_cards(group.cards, "block_per_energy", int(limits.minimum_sample))
	lines.append("- Фактична шкода HP на енергію — " + extremes(damage, "damage_per_energy") + ".")
	lines.append("- Створений блок на енергію — " + extremes(block, "block_per_energy") + ".")
	var common := PackedStringArray()
	for combo: Dictionary in group.combinations.slice(0, int(limits.top_combinations)):
		if int(combo.uses) >= int(limits.combination_minimum):
			common.append("`%s` ×%d" % [combo.id, combo.uses])
	lines.append("- Часті послідовності — %s." % (", ".join(common) if not common.is_empty() else "замало спостережень"))
	var observed_patterns := PackedStringArray()
	for combo: Dictionary in group.control_combinations:
		observed_patterns.append("`%s` ×%d" % [combo.id, combo.uses])
	lines.append("- Контрольні послідовності в симуляціях — %s." % ", ".join(observed_patterns))
	var enemies: Array = group.enemies.filter(func(enemy: Dictionary) -> bool:
		return not enemy.boss and enemy.loss_rate != null)
	enemies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.loss_rate > b.loss_rate or (a.loss_rate == b.loss_rate and a.hero_damage > b.hero_damage))
	if not enemies.is_empty():
		var enemy: Dictionary = enemies.front()
		lines.append("- Звичайний ворог із найбільшою часткою поразок — %s, %s з %d зустрічей." % [
			enemy.name, percent(enemy.loss_rate), enemy.encounters])
	for boss: Dictionary in group.enemies:
		if boss.boss and boss.encounters > 0:
			lines.append("- %s — %d зустрічей, перехід у II фазу %s, перемоги після переходу %s." % [
				boss.name, boss.encounters, percent(boss.phase_ii_reach_rate), percent(boss.phase_ii_win_rate)])
	lines.append("- Клятва — %d активацій (%s), перенесено %d блоку, поглинуто з перенесеного %d–%d." % [
		group.oath.activations, percent(group.oath.activation_rate), group.oath.carried,
		group.oath.absorbed_min, group.oath.absorbed_max])
	lines.append("- Скверна перед босом — у середньому %s карт і %s колоди. Кореляція з перемогою %s, n=%d." % [
		number(group.distributions.boss_blight.mean), percent(group.boss_blight_share.mean),
		number(group.boss_blight_correlation.pearson_r), group.boss_blight_correlation.n])
	lines.append("- Прогнози обміну — %d. Ходи, на яких ліміт звузив пошук — %d." % [group.forecasts, group.limited_turns])
	lines.append("")

static func ranked_cards(rows: Array, key: String, minimum: int) -> Array:
	var total_key := "block" if key == "block_per_energy" else "hp_damage"
	var ranked := rows.filter(func(row: Dictionary) -> bool:
		return int(row.played) >= minimum and row[key] != null and int(row[total_key]) > 0)
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[key] > b[key])
	return ranked

static func extremes(rows: Array, key: String) -> String:
	if rows.is_empty():
		return "замало розіграшів"
	var first: Dictionary = rows.front()
	var last: Dictionary = rows.back()
	var highest := "%s %s (n=%d)" % [first.name, number(first[key]), first.played]
	if rows.size() == 1:
		return highest
	return "найвище " + highest + ", найнижче %s %s (n=%d)" % [last.name, number(last[key]), last.played]

static func describe_diagnostics(lines: PackedStringArray, observations: Array) -> void:
	if observations.is_empty():
		lines.append("За заданими порогами й мінімальними вибірками спостережень немає.")
		return
	var printed := {}
	for item: Dictionary in observations:
		var count := int(printed.get(item.metric, 0))
		if count >= 4:
			continue
		printed[item.metric] = count + 1
		lines.append("- %s · %s/%s · `%s` · %s за порога %s, n=%d." % [
			DIAGNOSTIC_NAMES[item.metric], item.difficulty, item.strategy, item.subject,
			number(item.value), number(item.threshold), item.n])
	lines.append("")
	lines.append("Усього %d спостережень. Повний перелік містить `summary.json`." % observations.size())

static func percent(value: Variant) -> String:
	return "—" if value == null else "%.1f%%" % (100.0 * float(value))

static func number(value: Variant) -> String:
	return "—" if value == null else "%.2f" % float(value)


static func describe_effects(lines: PackedStringArray, groups: Array) -> void:
	lines.append_array(["## Стани й підготовка", "",
		"| Складність | Стратегія | Накладено станів | Невдалі спроби | Періодична шкода HP | Підготовлено | Використано | Зірвано | Втрачено при завершенні |",
		"| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"])
	for group: Dictionary in groups:
		var counts := [0, 0, 0, 0, 0, 0, 0]
		for row: Dictionary in group.statuses:
			counts[0] += int(row.get("applied", 0))
			counts[1] += int(row.get("failed", 0))
			counts[2] += int(row.get("periodic_hp", 0))
		for row: Dictionary in group.preparation:
			counts[3] += int(row.get("created", 0))
			counts[4] += int(row.get("used", 0))
			counts[5] += int(row.get("disrupted", 0))
			counts[6] += int(row.get("unused", 0))
		lines.append("| %s | %s | %d | %d | %d | %d | %d | %d | %d |" % ([group.difficulty, group.strategy] + counts))
	lines.append_array(["", "Прямі зміни номіналу й фактична періодична шкода наведені в statuses.csv. Перший удар з підготовкою має окрему оцінку внеску в HP у preparation.csv.", ""])
