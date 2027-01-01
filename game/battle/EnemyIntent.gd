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
	set_damage(result, damage, first_hit_reduction)
	return result

static func resolve_exchange(intent: Dictionary, hero_block: int, attacked: bool) -> Dictionary:
	var damage := int(intent.damage)
	if intent.has("damage_if_hero_block") and hero_block >= int(intent.block_threshold):
		damage = int(intent.damage_if_hero_block)
	if intent.has("damage_if_attacked") and attacked:
		damage = int(intent.damage_if_attacked)
	if damage == int(intent.damage):
		return intent
	var resolved := intent.duplicate()
	resolved.conditional_bonus = damage - int(intent.damage)
	set_damage(resolved, damage, int(intent.get("first_hit_reduction", 0)))
	return resolved

static func set_damage(intent: Dictionary, damage: int, first_hit_reduction: int) -> void:
	intent.damage = damage
	var hits: Array[int] = []
	for index in int(intent.hits):
		hits.append(maxi(0, damage - first_hit_reduction) if index == 0 else damage)
	intent.hit_damage = hits
	if first_hit_reduction > 0 and not hits.is_empty():
		intent.first_hit_reduction = first_hit_reduction

static func strike(intent: Dictionary, player: PlayerState) -> Dictionary:
	var blocked := 0
	var broken := 0
	var lost := 0
	var breach := false
	var injury_delta := 0
	var preparation_hp := 0
	var deltas: Array = intent.get("hit_outgoing_delta", [])
	var impacts: Array[Dictionary] = []
	var hit_count := int(intent.hits)
	for index in hit_count:
		var broken_before := 0
		if index == 1 and intent.get("break_block", false):
			breach = true
			var remaining := player.block >> 1
			broken = player.block - remaining
			broken_before = broken
			player.block = remaining
		var before := player.block
		var before_hp := player.hp
		var actual := player.take_damage(intent.hit_damage[index])
		lost += actual
		if not deltas.is_empty():
			injury_delta += int(deltas[index])
		if index == 0 and intent.has("first_hit_without_preparation"):
			var without := mini(before_hp, maxi(0, int(intent.first_hit_without_preparation) - before))
			preparation_hp = actual - without
		var absorbed := before - player.block
		blocked += absorbed
		if hit_count > 1:
			impacts.append({"blocked": absorbed, "hp_lost": actual, "broken_before": broken_before})
		if player.hp == 0:
			break
	return {"blocked":blocked, "broken":broken, "lost":lost, "breach":breach,
		"injury_delta": injury_delta, "preparation_hp": preparation_hp, "impacts": impacts}

static func total_damage(intent: Dictionary) -> int:
	var damage := 0
	for hit: int in intent.hit_damage:
		damage += hit
	return damage

static func damage_text(intent: Dictionary) -> String:
	var hits: Array = intent.hit_damage
	if hits.is_empty():
		return "0"
	var first: int = hits[0]
	if hits.size() == 1:
		return str(first)
	if hits.all(func(hit: int) -> bool: return hit == first):
		return "%d×%d" % [hits.size(), first]
	var values: PackedStringArray = []
	for hit in hits:
		values.append(str(hit))
	return " + ".join(values)

static func modify_hits(base: Dictionary, bonus: int, injured: bool) -> Dictionary:
	var statuses := preload("res://game/battle/BattleStatuses.gd")
	var response := base.duplicate()
	var hits: Array[int] = []
	var deltas: Array[int] = []
	var preparation_damage := 0
	var percent: int = statuses.OUTGOING_PERCENT if injured else 100
	for index in int(base.hits):
		var first_bonus := bonus if index == 0 else 0
		var nominal := int(base.damage) + first_bonus
		var scaled: int = statuses.scale(nominal, percent)
		var reduction := int(base.get("first_hit_reduction", 0)) if index == 0 else 0
		hits.append(maxi(0, scaled - reduction))
		deltas.append(scaled - nominal)
		if index == 0 and first_bonus > 0:
			var without: int = maxi(0, statuses.scale(int(base.damage), percent) - reduction)
			preparation_damage = int(hits[0]) - without
			response.first_hit_without_preparation = without
	response.hit_damage = hits
	response.hit_outgoing_delta = deltas
	response.preparation_damage = preparation_damage
	return response
