class_name EnemyIntent
extends RefCounted

static func snapshot(action: Dictionary, first_hit_reduction: int, previous_turn_without_attack: bool, seal_intact: bool) -> Dictionary:
	var result := action.duplicate()
	var damage := int(action.damage)
	if previous_turn_without_attack:
		damage = int(action.get("damage_after_no_attack", damage))
	if not seal_intact and action.has("damage_after_seal"):
		damage = int(action.damage_after_seal)
	else:
		result.erase("corruption_after_seal")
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
		return "%d×%d" % [first, hits.size()]
	var values: PackedStringArray = []
	for hit in hits:
		values.append(str(hit))
	return " + ".join(values)

static func describe(intent: Dictionary) -> String:
	var text := "%s шкоди" % damage_text(intent)
	if int(intent.block) > 0:
		text += " · +%d блоку" % intent.block
	if intent.has("first_hit_reduction"):
		text += "\nЗнак Витримки · −%d шкоди першого удару" % intent.first_hit_reduction
	if intent.get("break_block", false):
		text += "\nПролом · перед другим ударом залишок блоку зменшується вдвічі (округлення вниз)."
	if intent.has("energy_loss_on_hit"):
		text += "\nПри втраті HP: −%d енергії наступного ходу" % intent.energy_loss_on_hit
	var corruption := int(intent.get("corruption_on_survival", 0)) + int(intent.get("corruption_after_seal", 0))
	if corruption > 0:
		text += "\nЗа виживання: +%d Скверна" % corruption
	if intent.has("corruption_on_hit"):
		text += "\nПри втраті HP і виживанні: +%d Скверна" % intent.corruption_on_hit
	return text
