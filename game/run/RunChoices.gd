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

static func unavailable(effects: Dictionary, hero: PlayerState, cards: Array[String], profile: Dictionary, forced := false) -> String:
	var price := cost(effects, profile)
	if price >= hero.hp:
		return "Потрібно щонайменше %d HP." % (price + 1)
	if effects.has("remove") and (forced or effects.remove != CORRUPTION) and candidates(cards, effects).is_empty():
		return "У колоді немає карти, яку можна видалити за цією дією."
	return ""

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

static func describe(effects: Dictionary, hero: PlayerState, profile: Dictionary, difficulty: String) -> String:
	var lines: PackedStringArray = []
	var hp := cost(effects, profile)
	if hp > 0:
		lines.append("−%d HP" % hp)
	if effects.has("heal"):
		lines.append("+%d HP з %d можливих" % [mini(int(effects.heal), hero.hp_max - hero.hp), effects.heal])
	var spoil := corruption(effects, difficulty)
	if spoil > 0:
		lines.append("Скверна +%d" % spoil)
	if effects.has("remove"):
		var number := "до %d" % effects.remove_max if int(effects.remove_max) > 1 else "1"
		var category: String = {"any":"будь-яку карту", "ordinary":"звичайну карту", "corruption":"Скверну"}[effects.remove]
		lines.append("Видалити %s · %s" % [number, category])
	if effects.has("energy_second"):
		lines.append("+%d енергія на 1-му й 2-му ходах наступного бою" % effects.energy_first)
	elif effects.has("energy_first"):
		lines.append("+%d енергія на першому ході бою" % effects.energy_first)
	if effects.has("attack_modifier"):
		lines.append("%+d шкоди за удар у наступному бою" % effects.attack_modifier)
	if effects.has("encounter"):
		lines.append("Негайний бій")
	if effects.has("reward"):
		lines.append("Обрати одну нагороду")
	if effects.has("first_hit_reduction"):
		lines.append("Перший удар ворога в кожному бою: −%d шкоди до блоку" % effects.first_hit_reduction)
	return "\n".join(lines) if not lines.is_empty() else "Без наслідків."
