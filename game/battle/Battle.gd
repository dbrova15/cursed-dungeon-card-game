class_name DungeonBattle
extends RefCounted

const CORRUPTION := "corruption"
const Statuses := preload("res://game/battle/BattleStatuses.gd")
const Preparation := preload("res://game/battle/EnemyPreparation.gd")

class TurnResult:
	var number: int
	var intent_slot: int
	var enemy_hp_lost: int
	var hero_hp_lost: int
	var enemy_block_used: int
	var enemy_block_removed: int
	var hero_block_used: int
	var hero_block_broken: int
	var block_breach: bool
	var corruption_gained: int
	var enemy_action_corruption_gained: int
	var seal_broken: bool
	var continues: bool
	var enemy_block_gained: int
	var hero_block_carried: int
	var hero_block_after_response: int
	var energy_left: int
	var step_energy: int
	var pounce_loss: int
	var corruption_ignored: bool
	var attacks: Array[Dictionary] = []
	var incoming_impacts: Array[Dictionary] = []
	var card_effects: Array[Dictionary] = []
	var start_effects: Dictionary
	var unused_empower: int
	var metrics: Dictionary
	var status_events: Array[Dictionary]
	var preparation_events: Array[Dictionary]
	var response: Dictionary
	var applied_intent_status: String
	var periodic_hero_hp: int
	var periodic_enemy_hp: int

var player: PlayerState
var deck := DeckState.new()
var prepared: Array[String] = []
var enemy: Dictionary
var hp: int
var block := 0
var seal := false
var seal_broken_this_round := false
var intent_slot := 0
var intent: Dictionary
var round_number := 0
var carry: int
var hand_size: int
var draw_limit: int
var mulligan_limit: int
var mulligan_free: int
var mulligan_hp_cost: int
var mulligan_closed := false
var next_energy := 0
var next_draw := 0
var empower := 0
var reserve := 0
var attacked := false
var previous_attacked := false
var rng: RandomNumberGenerator
var collection: Array[String]
var turn_history: Array[TurnResult] = []
var scheduled_energy: Array[int] = []
var attack_modifier := 0
var first_hit_reduction := 0
var ignore_corruption := false
var modifier_sources: Array[Dictionary] = []
var turn_start: Dictionary = {}
var observe_metrics := false
var observe_feedback := false
var statuses: Statuses
var status_tuning: Dictionary
var preparation: Preparation

func _init(hero: PlayerState, cards: Array[String], foe: Dictionary, generator: RandomNumberGenerator,
		rules: Dictionary, oath_carry: int, profile: Dictionary, modifiers: Dictionary, reduction: int):
	player = hero
	player.reset_for_battle()
	collection = cards
	deck.draw_pile.assign(cards)
	enemy = foe
	hp = foe.hp
	seal = foe.seal
	rng = generator
	carry = oath_carry
	status_tuning = rules.get("status_tuning", {})
	hand_size = rules.hand_size
	draw_limit = rules.bonus_draw_limit
	mulligan_limit = rules.mulligan_limit
	mulligan_free = rules.mulligan_free
	mulligan_hp_cost = profile.mulligan_hp_cost
	scheduled_energy.assign([int(modifiers.get("energy_first", 0)), int(modifiers.get("energy_second", 0))])
	attack_modifier = modifiers.get("attack_modifier", 0)
	modifier_sources.assign(modifiers.get("sources", []))
	first_hit_reduction = reduction
	ignore_corruption = foe.get("ignore_first_corruption", false)
	shuffle_draw()

func shuffle_draw() -> void:
	for index in range(deck.draw_pile.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var card := deck.draw_pile[index]
		deck.draw_pile[index] = deck.draw_pile[other]
		deck.draw_pile[other] = card

func draw(count: int) -> void:
	for unused in count:
		if deck.draw_pile.is_empty():
			deck.draw_pile.assign(deck.discard_pile)
			deck.discard_pile.clear()
			shuffle_draw()
		if deck.draw_pile.is_empty():
			break
		deck.hand.append(deck.draw_pile.pop_back())

func begin_turn(action: int) -> void:
	round_number += 1
	if statuses != null:
		statuses.begin_exchange()
	var immunity_ended := seal_broken_this_round
	seal_broken_this_round = false
	intent_slot = action
	intent = EnemyIntent.snapshot(enemy.actions[action], first_hit_reduction, round_number > 1 and not previous_attacked, seal)
	player.start_turn()
	var hand_before := deck.hand.size()
	player.energy = energy_for_turn(round_number)
	if statuses != null and statuses.count(Statuses.EXHAUSTION) > 0:
		statuses.modifier(Statuses.EXHAUSTION, "energy", player.energy - base_energy(round_number))
	draw(requested_draw())
	turn_start = {
		"immunity_ended": immunity_ended, "energy": player.energy, "energy_delta": next_energy,
		"scheduled_energy": event_energy(round_number),
		"drawn": deck.hand.size() - hand_before, "bonus_drawn": maxi(0, deck.hand.size() - hand_before - hand_size),
		"first_hit_reduction": int(intent.get("first_hit_reduction", 0)), "acolyte_empowered": intent.get("empowered", false),
	}
	next_draw = 0
	next_energy = 0
	attacked = false
	empower = 0
	reserve = 0

func event_energy(turn: int) -> int:
	return scheduled_energy[turn - 1] if turn > 0 and turn <= scheduled_energy.size() else 0

func base_energy(turn: int) -> int:
	return maxi(0, player.energy_max + next_energy + event_energy(turn))

func energy_for_turn(turn: int) -> int:
	var penalty := 0 if statuses == null else statuses.energy_penalty(turn > round_number)
	return maxi(0, base_energy(turn) - penalty)

func requested_draw() -> int:
	return hand_size + mini(next_draw, draw_limit)

func mulligan_preview(indices: Array) -> Dictionary:
	if round_number != 1 or mulligan_closed:
		return {"cost":0, "reason":"mulligan.closed"}
	if indices.size() > mini(mulligan_limit, deck.draw_pile.size() + deck.discard_pile.size()):
		return {"cost":0, "reason":"mulligan.limit"}
	var seen := {}
	var corruption := 0
	for index in indices:
		if not index is int or index < 0 or index >= deck.hand.size() or seen.has(index):
			return {"cost":0, "reason":"mulligan.invalid"}
		seen[index] = true
		corruption += int(deck.hand[index] == CORRUPTION)
	var cost := (maxi(0, indices.size() - corruption - mulligan_free) + corruption) * mulligan_hp_cost
	return {
		"cost": cost, "reason": "mulligan.health" if cost >= player.hp else "",
		"free": mini(mulligan_free, indices.size() - corruption), "corruption": corruption,
	}

func mulligan(indices: Array) -> bool:
	var preview := mulligan_preview(indices)
	if not preview.reason.is_empty():
		return false
	var selected := indices.duplicate()
	selected.sort()
	selected.reverse()
	var aside: Array[String] = []
	for index in selected:
		aside.append(deck.hand.pop_at(index))
	player.hp -= int(preview.cost)
	draw(aside.size())
	deck.discard_pile.append_array(aside)
	mulligan_closed = true
	return true

func prepare(index: int) -> bool:
	if index < 0 or index >= deck.hand.size():
		return false
	var id := deck.hand[index]
	var card := Registry.get_card(id)
	if card.card_type == CORRUPTION or not player.can_pay_energy(card.cost):
		return false
	player.spend_energy(card.cost)
	prepared.append(deck.hand.pop_at(index))
	return true

func undo(index: int) -> bool:
	if index < 0 or index >= prepared.size():
		return false
	var id: String = prepared.pop_at(index)
	deck.hand.append(id)
	player.gain_energy(Registry.get_card(id).cost)
	return true

func apply_effects(effects: Dictionary, source := "", attack_count := 0) -> Dictionary:
	var report := {}
	var stripped := mini(block, int(effects.get("strip_enemy_block", 0)))
	if stripped > 0:
		block -= stripped
		report.enemy_block_removed = stripped
	if effects.has("damage"):
		report.attack = attack(effects)
	player.add_block(new_block(int(effects.get("block", 0)), Statuses.BONE_WEAKNESS))
	if effects.has("status") or effects.has("disruption"):
		apply_card_status(effects, report, source)
	empower += int(effects.get("empower", 0))
	var previous_draw := mini(next_draw, draw_limit)
	reserve = maxi(reserve, effects.get("reserve", 0))
	next_draw += int(effects.get("next_draw", 0))
	if not attacked:
		next_draw += int(effects.get("draw_without_attacks", 0))
	if attack_count == 1:
		next_draw += int(effects.get("draw_with_one_attack", 0))
	add_corruption_cards(effects.get("corruption", 0))
	report.draw = mini(next_draw, draw_limit) - previous_draw
	return report

func attack(effects: Dictionary) -> Dictionary:
	var report := damage_breakdown(effects, empower, block, player.block)
	var damage: int = report.damage
	var hp_before := hp
	var block_before := block
	report.immune = seal_broken_this_round
	empower = 0
	if statuses != null:
		statuses.modifier(Statuses.MUSCLE_DECAY, "damage", int(report.after_outgoing) - int(report.nominal))
		statuses.modifier(Statuses.BREACHED_DEFENSE, "damage", damage - int(report.after_outgoing))
	report.hp_lost = damage_enemy_hp(maxi(0, damage - block))
	block = maxi(0, block - damage)
	report.blocked = block_before - block
	if observe_metrics:
		report.overkill = 0 if report.immune else maxi(0, damage - int(report.blocked) - hp_before)
		report.phase_prevented = int(seal_broken_this_round and not report.immune)
	return report

func attack_damage(effects: Dictionary, bonus: int, enemy_block: int, hero_block: int) -> int:
	return damage_breakdown(effects, bonus, enemy_block, hero_block).damage

func damage_breakdown(effects: Dictionary, bonus: int, enemy_block: int, hero_block: int) -> Dictionary:
	var vs_block := int(effects.get("vs_block", 0)) if enemy_block > 0 else 0
	var oath_block := int(effects.get("with_oath_block", 0)) if hero_block > 0 and carry > 0 else 0
	var vs_attack := int(effects.get("vs_attack", 0)) if int(intent.get("hits", 0)) > 0 else 0
	var nominal := maxi(0, int(effects.damage) + bonus + attack_modifier + vs_block + oath_block + vs_attack)
	var report := {"damage": nominal, "empower": bonus, "modifier": attack_modifier,
		"vs_block": vs_block, "oath_block": oath_block, "vs_attack": vs_attack}
	if statuses != null:
		var outgoing := Statuses.OUTGOING_PERCENT if statuses.count(Statuses.MUSCLE_DECAY) > 0 else 100
		var incoming := Statuses.INCOMING_PERCENT if statuses.count(Statuses.BREACHED_DEFENSE) > 0 else 100
		report.nominal = nominal
		report.after_outgoing = Statuses.scale(nominal, outgoing)
		report.damage = Statuses.scale(nominal, outgoing, incoming)
	return report

func damage_enemy_hp(damage: int) -> int:
	var before := hp
	if not seal_broken_this_round:
		hp = maxi(0, hp - damage)
	if hp == 0 and seal:
		seal = false
		seal_broken_this_round = true
		hp = int(enemy.get("hp_after_seal", 1))
		add_corruption_cards(1)
		# У штатному бою печать відновлює HP після удару. Історичні профілі рахують 1 HP як залишок.
		if enemy.has("hp_after_seal"):
			return before
	return before - hp

func add_corruption_cards(count: int) -> void:
	for unused in count:
		collection.append(CORRUPTION)
		deck.discard_pile.append(CORRUPTION)

func incoming_damage() -> int:
	return EnemyIntent.total_damage(announced_response())

func announced_response() -> Dictionary:
	return response_for(intent)

func response_for(base: Dictionary) -> Dictionary:
	var bonus := int(preparation.bonus.get("damage", 0)) if preparation != null else 0
	var injured := statuses != null and statuses.count(Statuses.INJURY) > 0
	var broken := statuses != null and statuses.count(Statuses.BROKEN_STANCE) > 0
	if not injured and not broken and (preparation == null or preparation.bonus.is_empty()):
		return base
	var response := EnemyIntent.modify_hits(base, bonus, injured)
	response.effective_block = new_block(int(base.block), Statuses.BROKEN_STANCE, false)
	return response

func end_turn() -> void:
	var result := TurnResult.new()
	result.number = round_number
	result.intent_slot = intent_slot
	result.start_effects = turn_start
	var enemy_block_before := block
	var cards_before := collection.size()
	if observe_metrics:
		result.metrics = {
			"hero_block_before": player.block, "energy_left": player.energy,
			"can_prepare_more": deck.hand.any(func(id: String) -> bool:
				return id != CORRUPTION and player.can_pay_energy(Registry.get_card(id).cost)),
			"phase": ("I" if seal else "II") if enemy.get("boss", false) else "",
		}
	resolve_prepared(result)
	result.enemy_block_used = enemy_block_before - block - result.enemy_block_removed
	result.seal_broken = seal_broken_this_round
	result.unused_empower = empower
	prepared.clear()
	deck.discard_pile.append_array(deck.hand)
	deck.hand.clear()
	if observe_metrics:
		result.metrics.enemy_block_expired = block
	block = 0
	var base := EnemyIntent.resolve_exchange(intent, player.block, attacked)
	var response := response_for(base)
	if observe_feedback or statuses != null or preparation != null or base.has("status") or base.has("prepare"):
		result.response = response
	var hits := EnemyIntent.strike(response, player)
	result.incoming_impacts = hits.impacts
	if statuses != null:
		statuses.modifier(Statuses.INJURY, "damage", int(hits.injury_delta))
	if not response.hit_damage.is_empty():
		first_hit_reduction = 0
	result.hero_hp_lost = hits.lost
	result.hero_block_used = hits.blocked
	result.hero_block_broken = hits.broken
	result.block_breach = hits.breach
	if observe_metrics:
		result.metrics.block_after_response = player.block
		result.metrics.conditional_bonus = int(response.get("conditional_bonus", 0))
		result.metrics.raw_incoming = EnemyIntent.total_damage(response)
		result.metrics.hits = int(response.hits)
		result.metrics.attacked = attacked
	if player.hp > 0:
		block = new_block(int(intent.block), Statuses.BROKEN_STANCE)
		result.enemy_block_gained = block
		apply_enemy_aftereffects(hits.lost, result)
	apply_response_statuses(response, hits, result)
	finish_status_exchange(result)
	result.continues = player.hp > 0 and hp > 0
	if observe_feedback:
		result.hero_block_after_response = player.block
		result.energy_left = player.energy
	if result.continues:
		if result.seal_broken:
			next_energy += int(enemy.get("hero_energy_after_seal", 0))
		player.block = mini(carry, player.block) if player.energy > 0 else 0
		result.hero_block_carried = player.block
	else:
		player.block = 0
		next_draw = 0
		next_energy = 0
		clear_temporary("battle_end")
	collect_temporary_events(result)
	player.end_turn()
	previous_attacked = attacked
	result.corruption_gained = collection.size() - cards_before
	if observe_metrics:
		result.metrics.hero_hp_after = player.hp
		result.metrics.enemy_hp_after = hp
	turn_history.append(result)

func resolve_prepared(result: TurnResult) -> void:
	var attack_count := 0
	for id in prepared:
		if Registry.get_card(id).card_type == "attack":
			attack_count += 1
	attacked = attack_count > 0
	for index in prepared.size():
		var id := prepared[index]
		var model := Registry.get_card(id)
		var before_block := player.block
		var before_draw := next_draw
		var before_reserve := reserve
		var report := apply_effects(model.effects, id, attack_count)
		result.enemy_block_removed += int(report.get("enemy_block_removed", 0))
		report.id = id
		if observe_metrics or observe_feedback:
			report.energy = int(model.cost)
			report.block = player.block - before_block
			report.corruption = int(model.effects.get("corruption", 0))
		if observe_metrics:
			report.draw_requested = next_draw - before_draw
			report.step_planned = 0 if attacked else reserve - before_reserve
			report.empower = int(model.effects.get("empower", 0))
		if report.has("attack"):
			var attack_report: Dictionary = report.attack
			attack_report.index = index
			attack_report.id = id
			result.enemy_hp_lost += int(attack_report.hp_lost)
			result.attacks.append(attack_report)
		result.card_effects.append(report)
		deck.discard_pile.append(id)

func apply_enemy_aftereffects(hp_lost: int, result: TurnResult) -> void:
	next_energy = 0 if attacked else reserve
	result.step_energy = next_energy
	var corruption := int(intent.get("corruption_on_survival", 0)) + int(intent.get("corruption_after_seal", 0))
	if hp_lost > 0:
		result.pounce_loss = int(intent.get("energy_loss_on_hit", 0))
		next_energy -= result.pounce_loss
		corruption += int(intent.get("corruption_on_hit", 0))
	if corruption > 0 and ignore_corruption:
		ignore_corruption = false
		result.corruption_ignored = true
		corruption -= 1
	add_corruption_cards(corruption)
	result.enemy_action_corruption_gained = corruption


func status_state() -> Dictionary:
	return {"active": {}, "pending": {}} if statuses == null else statuses.public_state()

func prepared_bonus() -> Dictionary:
	return {} if preparation == null else preparation.bonus.duplicate()

func create_statuses() -> void:
	if statuses == null:
		statuses = Statuses.new(status_tuning)
	statuses.observing = observe_metrics or observe_feedback

func create_preparation() -> void:
	if preparation == null:
		preparation = Preparation.new()
	preparation.observing = observe_metrics or observe_feedback

func apply_card_status(effects: Dictionary, report: Dictionary, source: String) -> void:
	if effects.has("disruption"):
		create_preparation()
		report.disrupted = preparation.disrupt(round_number)
	if effects.has("status"):
		create_statuses()
		var status: String = effects.status
		var failure := ""
		if status != Statuses.BROKEN_STANCE and int(report.attack.hp_lost) <= 0:
			failure = "immune" if report.attack.immune else "no_hp_loss"
		report.status_applied = statuses.apply(status, source, failure)

func apply_response_statuses(response: Dictionary, hits: Dictionary, result: TurnResult) -> void:
	var hp_lost := int(hits.lost)
	if int(response.hits) > 0 and preparation != null and not preparation.bonus.is_empty():
		var applied := false
		if preparation.bonus.has("status"):
			applied = apply_hero_status(preparation.bonus.status, false, hp_lost, "preparation")
		preparation.consume(round_number, int(response.get("preparation_damage", 0)), int(hits.preparation_hp), applied)
	if response.has("status"):
		var applied := apply_hero_status(response.status, response.status_on_hp_loss, hp_lost, "intent_" + str(intent_slot))
		if applied:
			result.applied_intent_status = response.status
			if response.status == Statuses.EXHAUSTION:
				result.pounce_loss = 1
	if response.has("prepare"):
		create_preparation()
		preparation.create(response.prepare, round_number)

func apply_hero_status(id: String, require_hp_loss: bool, hp_lost: int, source: String) -> bool:
	create_statuses()
	var failure := "hero_dead" if player.hp == 0 else "no_hp_loss" if require_hp_loss and hp_lost == 0 else ""
	return statuses.apply(id, source, failure)

func new_block(nominal: int, id: String, measure := true) -> int:
	if statuses == null or nominal == 0 or statuses.count(id) == 0:
		return nominal
	var gained := Statuses.scale(nominal, statuses.block_percent(id))
	if measure:
		statuses.modifier(id, "block", gained - nominal)
	return gained

func finish_status_exchange(result: TurnResult) -> void:
	if statuses == null:
		return
	var ticked := player.hp > 0 and hp > 0
	if ticked:
		resolve_periodic(result)
	statuses.finish_exchange(ticked)

func resolve_periodic(result: TurnResult) -> void:
	var hero_due := statuses.count(Statuses.FLESH_ROT) > 0
	var enemy_due := statuses.count(Statuses.LACERATION) > 0
	if hero_due:
		var lost := mini(player.hp, statuses.tick_damage(Statuses.FLESH_ROT))
		player.hp -= lost
		if player.hp == 0:
			player.die()
		result.hero_hp_lost += lost
		result.periodic_hero_hp = lost
		statuses.tick(Statuses.FLESH_ROT, lost, player.hp == 0, false, false)
	if enemy_due:
		var immune := seal_broken_this_round
		var lost := damage_enemy_hp(statuses.tick_damage(Statuses.LACERATION))
		result.enemy_hp_lost += lost
		result.periodic_enemy_hp = lost
		result.seal_broken = seal_broken_this_round
		statuses.tick(Statuses.LACERATION, lost, hp == 0, not immune and seal_broken_this_round, immune)

func clear_temporary(reason: String) -> void:
	if statuses != null:
		statuses.clear(reason)
	if preparation != null:
		preparation.clear(round_number)

func collect_temporary_events(result: TurnResult) -> void:
	if statuses != null and (observe_metrics or observe_feedback):
		result.status_events = statuses.drain()
	if preparation != null and (observe_metrics or observe_feedback):
		result.preparation_events = preparation.drain()
