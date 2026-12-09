extends RefCounted

static func analyze(groups: Array[Dictionary], thresholds: Dictionary) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for group in groups:
		within_group(results, group, thresholds)
		across_groups(results, group, groups, thresholds)
	return results

static func within_group(results: Array[Dictionary], group: Dictionary, limits: Dictionary) -> void:
	var minimum := int(limits.minimum_sample)
	for card: Dictionary in group.cards:
		if card.type != "corruption":
			flag(results, group, card.id, "rare_play_rate", card.play_rate, card.hand, minimum, limits, true)
		flag(results, group, card.id, "high_damage_per_energy", card.damage_per_energy, card.played, minimum, limits)
		flag(results, group, card.id, "high_block_per_energy", card.block_per_energy, card.played, minimum, limits)
	for combo: Dictionary in group.combinations:
		flag(results, group, combo.id, "dominant_finish_rate", combo.finish_rate, combo.uses, limits.combination_minimum, limits)
	flag(results, group, "oath_fortitude", "low_oath_rate", group.oath.activation_rate, group.oath.turns, minimum, limits, true)
	for enemy: Dictionary in group.enemies:
		flag(results, group, enemy.id, "long_mean_fight", enemy.duration.mean, enemy.encounters, minimum, limits)
		var losses := int(group.lost)
		var share: Variant = float(enemy.lost) / losses if losses > 0 else null
		flag(results, group, enemy.id, "loss_concentration", share, losses, minimum, limits)
	var blight: Dictionary = group.boss_blight_share
	flag(results, group, "pre_boss", "high_boss_blight", blight.mean, blight.n, minimum, limits)
	for event: Dictionary in group.events:
		if event.choice != "*":
			flag(results, group, event.id + "/" + event.choice, "low_outcome_benefit",
				event.benefit_rate, int(event.get("taken", 0)), minimum, limits, true)
	for reward: Dictionary in group.rewards:
		flag(results, group, reward.id, "low_outcome_benefit", reward.benefit_per_award,
			int(reward.get("taken", 0)), minimum, limits, true)

static func across_groups(results: Array[Dictionary], group: Dictionary, groups: Array[Dictionary], limits: Dictionary) -> void:
	for other in groups:
		if group.win_rate == null or other.win_rate == null:
			continue
		var minimum := int(limits.minimum_sample)
		var n := mini(int(group.won + group.lost), int(other.won + other.lost))
		if group.strategy in ["aggressive", "defensive"] and other.strategy == "balanced" and other.difficulty == group.difficulty:
			flag(results, group, "vs_balanced", "strategy_gap", float(group.win_rate) - float(other.win_rate), n, minimum, limits)
		if group.strategy == other.strategy and ((group.difficulty == "easy" and other.difficulty == "normal") \
				or (group.difficulty == "normal" and other.difficulty == "hardcore")):
			flag(results, group, "vs_" + str(other.difficulty), "small_difficulty_gap",
				float(group.win_rate) - float(other.win_rate), n, minimum, limits, true)

static func flag(results: Array[Dictionary], group: Dictionary, subject: String, metric: String, value: Variant,
		sample: int, minimum: int, limits: Dictionary, lower := false) -> void:
	if value == null or sample < minimum:
		return
	var threshold := float(limits[metric])
	if (float(value) < threshold if lower else float(value) > threshold):
		results.append({"strategy": group.strategy, "difficulty": group.difficulty, "subject": subject,
			"metric": metric, "value": value, "n": sample, "minimum_n": minimum, "threshold": threshold,
			"direction": "below" if lower else "above"})
