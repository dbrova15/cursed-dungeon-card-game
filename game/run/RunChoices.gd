class_name RunChoices
extends RefCounted

const CORRUPTION := "corruption"

static func candidates(cards: Array[String], effects: Dictionary) -> Array[int]:
	var indices: Array[int] = []
	if cards.size() <= 1 or not effects.has("remove"):
		return indices
	for index in cards.size():
		var corrupt := cards[index] == CORRUPTION
		match effects.remove:
			"any": indices.append(index)
			"ordinary":
				if not corrupt:
					indices.append(index)
			"corruption":
				if corrupt:
					indices.append(index)
	return indices

static func corruption_targets(cards: Array[String], effects: Dictionary) -> Array[int]:
	var indices := candidates(cards, effects)
	indices.resize(mini(indices.size(), mini(int(effects.remove_max), maxi(0, cards.size() - 1))))
	return indices

static func cost(effects: Dictionary, profile: Dictionary) -> int:
	var value: Variant = effects.get("hp_cost", 0)
	return int(profile.event_hp_cost) if value is String else int(value)

static func corruption(effects: Dictionary, difficulty: String) -> int:
	var ordinary := int(effects.get("corruption", 0))
	return int(effects.get("hardcore_corruption", ordinary)) if difficulty == "hardcore" else ordinary

static func unavailable(effects: Dictionary, hero: PlayerState, cards: Array[String], profile: Dictionary) -> Dictionary:
	var price := cost(effects, profile)
	if price >= hero.hp:
		return {"kind": "minimum_hp", "arguments": {"hp": price + 1}}
	if effects.get("remove") == CORRUPTION:
		if CORRUPTION not in cards:
			return {"kind": "no_corruption"}
		if corruption_targets(cards, effects).is_empty():
			return {"kind": "last_card"}
	elif effects.has("remove") and candidates(cards, effects).is_empty():
		return {"kind": "no_target"}
	return {}

static func valid_targets(indices: Array, cards: Array[String], effects: Dictionary) -> bool:
	var limit := mini(int(effects.get("remove_max", 0)), cards.size() - 1)
	if indices.is_empty() or indices.size() > limit:
		return false
	var allowed := candidates(cards, effects)
	var seen := {}
	for index in indices:
		if not index is int or index not in allowed or seen.has(index):
			return false
		seen[index] = true
	return true

static func effect_values(effects: Dictionary, hero: PlayerState, profile: Dictionary, difficulty: String, cards: Array[String]) -> Dictionary:
	var values := effects.duplicate()
	values.hp_cost = cost(effects, profile)
	values.corruption = corruption(effects, difficulty)
	for key in ["remove_max", "energy_first", "energy_second", "attack_modifier", "first_hit_reduction"]:
		if values.has(key):
			values[key] = int(values[key])
	if effects.get("remove") == CORRUPTION:
		values.remove_count = corruption_targets(cards, effects).size()
	if effects.has("heal"):
		values.maximum_heal = int(effects.heal)
		values.heal = mini(values.maximum_heal, hero.hp_max - hero.hp)
	return values
