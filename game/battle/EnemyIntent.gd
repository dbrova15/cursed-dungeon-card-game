class_name EnemyIntent
extends RefCounted

static func snapshot(action: Dictionary, first_hit_reduction: int, previous_turn_without_attack: bool, seal_intact: bool) -> Dictionary:
	var result := action.duplicate()
	var damage := int(action.damage)
	if previous_turn_without_attack:
		damage = int(action.get("damage_after_no_attack", damage))
		if action.has("damage_after_no_attack"):
			result.empowered = true
			result.base_damage = int(action.damage)
	if not seal_intact and action.has("damage_after_seal"):
		damage = int(action.damage_after_seal)
	else:
		result.erase("corruption_after_seal")
	if action.has("damage_after_seal"):
		result.announced_phase = "I" if seal_intact else "II"
	result.damage = damage
	var hits: Array[int] = []
	for index in int(action.hits):
		hits.append(maxi(0, damage - first_hit_reduction) if index == 0 else damage)
	result.hit_damage = hits
	if first_hit_reduction > 0:
		result.first_hit_reduction = first_hit_reduction
	return result

static func strike(intent: Dictionary, player: PlayerState) -> Dictionary:
	var blocked := 0
	var broken := 0
	var lost := 0
	var breach := false
	for index in int(intent.hits):
		if index == 1 and intent.get("break_block", false):
			breach = true
			var remaining := player.block >> 1
			broken = player.block - remaining
			player.block = remaining
		var before := player.block
		lost += player.take_damage(intent.hit_damage[index])
		blocked += before - player.block
		if player.hp == 0:
			break
	return {"blocked":blocked, "broken":broken, "lost":lost, "breach":breach}

static func damage_text(intent: Dictionary) -> String:
	var hits: Array = intent.hit_damage
	var first: int = hits[0]
	if hits.size() == 1:
		return str(first)
	if hits.all(func(hit: int) -> bool: return hit == first):
		return "%d×%d" % [hits.size(), first]
	var values: PackedStringArray = []
	for hit in hits:
		values.append(str(hit))
	return " + ".join(values)
