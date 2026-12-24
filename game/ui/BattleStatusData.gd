class_name BattleStatusData
extends RefCounted

const Effects := preload("res://game/ui/CardEffects.gd")

static func event_energy_metric(battle: DungeonBattle, turn: int, active: bool) -> Dictionary:
	var amount := signed_value(battle.event_energy(turn))
	var entry := metric("energy", amount, "status.event_energy", {"amount": amount}, "", "status.event_energy_label")
	entry.event_sources = battle.modifier_sources
	entry.event_turn = turn
	entry.event_active = active
	entry.mention_future = false
	return entry

static func enemy(battle: DungeonBattle, has_intent: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if battle.block > 0:
		rows.append(metric("block", battle.block, "status.enemy_block"))
	var block := battle.new_block(int(battle.intent.block), DungeonBattle.Statuses.BROKEN_STANCE, false) if has_intent else 0
	if block > 0:
		rows.append(metric("block", block, "status.planned_block",
			{"count": block, "enemy_id": battle.enemy.id, "slot": battle.intent_slot}, Effects.CLOCK))
	if has_intent and battle.intent.get("empowered", false):
		var bonus := int(battle.intent.damage) - int(battle.intent.base_damage)
		rows.append(metric("damage", signed_value(bonus), "status.acolyte",
			{"base": battle.intent.base_damage, "damage": battle.intent.damage, "enemy_id": battle.enemy.id, "slot": battle.intent_slot}))
	if battle.ignore_corruption:
		rows.append(metric("corruption", 1, "status.whisper", {}, Effects.CONDITIONAL))
	if battle.enemy.seal:
		rows.append(metric("block", "I" if battle.seal else "II", "status.priest_phase_one" if battle.seal else "status.priest_phase_two"))
		if battle.seal:
			rows.append(metric("block", "", "status.will_ready", {}, Effects.PROTECTED + Effects.CONDITIONAL))
		elif battle.seal_broken_this_round:
			rows.append(metric("block", "", "status.immunity", {}, Effects.PROTECTED))
	rows.append_array(status_rows(battle, DungeonBattle.Statuses.ENEMY))
	var prepared := battle.prepared_bonus()
	if not prepared.is_empty():
		var bonus := int(prepared.get("damage", 0))
		var entry := metric("damage", "+%d" % bonus if bonus > 0 else "", "effect_f.prep_label", {}, Effects.CLOCK)
		entry.localized_detail = BattleEffectText.preparation_details.bind(battle, prepared, "effect_f.preparation_held")
		rows.append(entry)
	return rows

static func status_rows(battle: DungeonBattle, ids: Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if battle.statuses == null:
		return rows
	var states := battle.status_state()
	var visible_count := 0
	var lines: Array[Callable] = []
	var hover_lines: Array[Callable] = []
	for id: String in ids:
		var active := int(states.active.get(id, 0))
		var pending := int(states.pending.get(id, 0))
		if active > 0 or pending > 0:
			visible_count += 1
			lines.append(BattleEffectText.state_details.bind(battle, id, active, pending))
			hover_lines.append(BattleEffectText.state_details.bind(battle, id, active, pending, true))
	if visible_count > 0:
		var entry := metric("health", visible_count, "effect_f.status_label", {}, Effects.CLOCK, "effect_f.status_label")
		entry.localized_detail = detail_lines.bind(lines)
		entry.hover_detail = detail_lines.bind(hover_lines)
		rows.append(entry)
	return rows

static func detail_lines(sources: Array[Callable]) -> String:
	var lines: PackedStringArray = []
	for source in sources:
		lines.append(source.call())
	return "\n".join(lines)

static func metric(icon: String, value: Variant, detail: String, arguments := {}, marker := "", caption := "") -> Dictionary:
	return {"icon": icon, "value": str(value), "detail": detail, "arguments": arguments, "marker": marker, "caption": caption}

static func signed_value(amount: int) -> String:
	return "%+d" % amount if amount >= 0 else "−%d" % absi(amount)
