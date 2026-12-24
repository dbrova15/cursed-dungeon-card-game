class_name BattleEffectText
extends RefCounted

const Status := DungeonBattle.Statuses

static func status_name(id: String) -> String:
	return Localization.text("effect_f." + id)

static func state_amount(battle: DungeonBattle, id: String) -> String:
	var tuning := battle.statuses.tuning if battle.statuses != null else battle.status_tuning
	return configured_state_amount(tuning, id)

static func configured_state_amount(tuning: Dictionary, id: String) -> String:
	match id:
		Status.MUSCLE_DECAY, Status.INJURY:
			return "−%d%%" % (100 - Status.OUTGOING_PERCENT)
		Status.BONE_WEAKNESS, Status.BROKEN_STANCE:
			return "−%d%%" % (100 - Status.parameter(tuning, id, "block_percent", Status.BLOCK_PERCENT))
		Status.BREACHED_DEFENSE:
			return "+%d%%" % (Status.INCOMING_PERCENT - 100)
		Status.EXHAUSTION:
			return "−1"
		Status.FLESH_ROT, Status.LACERATION:
			return "−%d" % Status.parameter(tuning, id, "tick_damage", Status.PERIODIC_DAMAGE)
	return ""

static func state_details(battle: DungeonBattle, id: String, active: int, pending: int, compact := false) -> String:
	var kind := state_timing(id)
	var stage := "active" if active > 0 else "pending"
	var start := Localization.text("effect_f.details_start_" + stage)
	var trigger := Localization.text("effect_f.details_when_" + kind, {"start": start})
	if kind == "energy" and active > 0:
		trigger = Localization.text("effect_f.details_energy_applied")
	var duration := state_duration(kind, active if active > 0 else pending)
	if active > 0 and pending > 0:
		duration = Localization.text("effect_f.details_renewal", {
			"current": duration, "next": state_duration(kind, maxi(active - 1, pending)),
		})
	if compact:
		var short_kind := "tick" if kind == "tick" else "state"
		var short_trigger := Localization.text("effect_f.details_compact_" + short_kind + "_" + stage)
		return Localization.text("effect_f.details_compact", {
			"title": status_name(id), "effect": state_change(battle, id),
			"timing": short_trigger, "duration": duration,
		})
	return detail_card(status_name(id), state_change(battle, id), trigger, duration)

static func state_timing(id: String) -> String:
	if id in Status.PERIODIC:
		return "tick"
	match id:
		Status.EXHAUSTION:
			return "energy"
		Status.BONE_WEAKNESS, Status.BROKEN_STANCE:
			return "block"
	return "attack"

static func state_change(battle: DungeonBattle, id: String) -> String:
	return "%s %s" % [state_amount(battle, id), Localization.text("effect_f." + id + ".unit")]

static func state_duration(kind: String, count: int) -> String:
	var unit := "exchange"
	if kind == "tick":
		unit = "tick"
	elif kind == "energy":
		unit = "turn"
	return Localization.quantity("effect_f.details_" + unit, count)

static func preparation_details(battle: DungeonBattle, spec: Dictionary, timing: String) -> String:
	var trigger: String
	var effect: String
	var duration: String
	if spec.has("status"):
		var id: String = spec.status
		var tuning := battle.statuses.tuning if battle.statuses != null else battle.status_tuning
		effect = "%s · %s" % [status_name(id), state_change(battle, id)]
		trigger = Localization.text("effect_f.details_ritual_trigger")
		duration = state_duration(state_timing(id), Status.parameter(tuning, id, "duration", int(Status.DURATION[id])))
	else:
		effect = Localization.text("effect_f.details_preparation_damage", {"damage": int(spec.damage)})
		trigger = Localization.text("effect_f.details_preparation_trigger")
		duration = Localization.text("effect_f.details_preparation_once")
	return detail_card(Localization.text("effect_f.prep_label"), effect,
		Localization.text(timing, {"effect": trigger}), duration)

static func detail_card(title: String, effect: String, timing: String, duration: String) -> String:
	return Localization.text("effect_f.details_card", {
		"title": title, "effect": effect, "timing": timing, "duration": duration,
	})

static func preparation(spec: Dictionary) -> String:
	if spec.has("damage"):
		return Localization.text("effect_f.prepare_damage", {"damage": int(spec.damage)})
	return Localization.text("effect_f.prepare_ritual", {"status": status_name(spec.status)})

static func intent_detail(face: int, base: Dictionary, response: Dictionary, has_seal: bool,
		seal_ready: bool, prepared: Dictionary) -> String:
	var detail := intent_description(base, response, has_seal, seal_ready, prepared)
	return Localization.text("hud.intent_detail", {"face": face, "detail": detail})

static func intent_description(base: Dictionary, response: Dictionary, has_seal: bool,
		seal_ready: bool, prepared: Dictionary) -> String:
	var detail := RunText.intent(base)
	if response != base:
		detail += "\n" + Localization.text("effect_f.adjusted_intent", {
			"hits": EnemyIntent.damage_text(response), "block": int(response.get("effective_block", response.block)),
		})
	if base.has("status"):
		var condition := "effect_f.intent_hp" if base.status_on_hp_loss else "effect_f.intent_survive"
		detail += "\n" + Localization.text(condition, {"status": status_name(base.status)})
	if base.has("prepare"):
		detail += "\n" + Localization.text("effect_f.preparation_now", {"effect": preparation(base.prepare)})
	if not prepared.is_empty():
		detail += "\n" + Localization.text("effect_f.preparation_held", {"effect": preparation(prepared)})
	if has_seal:
		detail += "\n" + RunText.lethal_passive_status(seal_ready)
	return detail

static func exchange(result: DungeonBattle.TurnResult, battle: DungeonBattle) -> PackedStringArray:
	var lines: PackedStringArray = []
	if not battle.observe_feedback:
		return lines
	lines.append(Localization.text("effect_f.direct", {
		"hero": result.hero_hp_lost - result.periodic_hero_hp,
		"enemy": result.enemy_hp_lost - result.periodic_enemy_hp,
	}))
	for event in result.status_events:
		var line := status_event(event, battle)
		if not line.is_empty():
			lines.append(line)
	for event in result.preparation_events:
		lines.append(Localization.text("effect_f.prep_" + event.kind, event))
	if result.continues:
		var carry_key := "effect_f.carry_energy"
		if result.hero_block_after_response == 0:
			carry_key = "effect_f.carry_no_block"
		elif result.energy_left == 0:
			carry_key = "effect_f.carry_no_energy"
		elif battle.carry == 0:
			carry_key = "effect_f.carry_no_oath"
		lines.append(Localization.text(carry_key, {"block": result.hero_block_carried}))
	return lines

static func status_event(event: Dictionary, battle: DungeonBattle) -> String:
	var args := event.duplicate()
	args.status = status_name(event.id)
	match event.kind:
		"application":
			args.source_name = source_text(event.source, battle)
			if not event.failure.is_empty():
				return Localization.text("effect_f.failed_" + event.failure, args)
			return Localization.text("effect_f.refresh" if event.refresh else "effect_f.applied", args)
		"tick":
			return Localization.text("effect_f.tick_immune" if event.immune else "effect_f.tick", args)
		"duration":
			return Localization.text("effect_f.expired", args)
		"missed":
			return Localization.text("effect_f.missed", args)
	return ""

static func source_text(source: String, battle: DungeonBattle) -> String:
	if source == "preparation":
		return Localization.text("effect_f.prep_label")
	if source.begins_with("intent_"):
		return ContentText.intent(battle.enemy.id, int(source.trim_prefix("intent_")))
	return ContentText.title("card", source)

static func forecast(battle: DungeonBattle, projection: Dictionary) -> String:
	var result: DungeonBattle.TurnResult = projection.result
	var lines: PackedStringArray = []
	lines.append(Localization.text("effect_f.projected_hp", {
		"hero_before": battle.player.hp, "hero": projection.hero_hp, "enemy_before": battle.hp, "enemy": projection.enemy_hp,
	}))
	lines.append(Localization.text("effect_f.projected_response", {
		"hits": EnemyIntent.damage_text(result.response), "block": result.hero_block_used,
		"hero": result.hero_hp_lost - result.periodic_hero_hp,
	}))
	for attack in result.attacks:
		lines.append(Localization.text("effect_f.projected_attack", {
			"card": ContentText.title("card", attack.id), "nominal": attack.get("nominal", attack.damage),
			"damage": attack.damage, "blocked": attack.blocked, "hp": attack.hp_lost,
		}))
		lines.append_array(RunText.attack_effects(attack))
	lines.append_array(exchange(result, battle))
	if result.seal_broken:
		lines.append(Localization.text("journal.priest_transition"))
	if not result.continues:
		lines.append(Localization.text("effect_f.projected_loss" if projection.hero_hp == 0 else "effect_f.projected_win"))
	else:
		var next: Dictionary = projection.next_turn
		for id: String in next.get("ticks", {}):
			var tick: Dictionary = next.ticks[id]
			lines.append(Localization.text("effect_f.projected_tick", {
				"status": status_name(id), "exchange": tick.exchange, "damage": tick.damage,
			}))
		var upcoming: Dictionary = projection.get("preparation", {})
		if not upcoming.is_empty():
			lines.append(Localization.text("effect_f.preparation_held", {"effect": preparation(upcoming)}))
	return "\n".join(lines)
