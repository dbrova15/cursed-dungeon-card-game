class_name DungeonBattle
extends RefCounted

const CORRUPTION := "corruption"

class TurnResult:
	var number: int
	var intent_slot: int
	var enemy_hp_lost: int
	var hero_hp_lost: int
	var enemy_block_used: int
	var hero_block_used: int
	var hero_block_broken: int
	var block_breach: bool
	var corruption_gained: int
	var seal_broken: bool
	var continues: bool
	var enemy_block_gained: int
	var hero_block_carried: int
	var step_energy: int
	var pounce_loss: int
	var corruption_ignored: bool
	var attacks: Array[Dictionary] = []
	var card_effects: Array[Dictionary] = []
	var start_effects: Dictionary
	var unused_empower: int
	var metrics: Dictionary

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
	var immunity_ended := seal_broken_this_round
	seal_broken_this_round = false
	intent_slot = action
	intent = EnemyIntent.snapshot(enemy.actions[action], first_hit_reduction, round_number > 1 and not previous_attacked, seal)
	player.start_turn()
	var hand_before := deck.hand.size()
	player.energy = energy_for_turn(round_number)
	draw(requested_draw())
	turn_start = {
		"immunity_ended": immunity_ended, "energy": player.energy, "energy_delta": next_energy,
		"scheduled_energy": event_energy(round_number),
		"drawn": deck.hand.size() - hand_before, "bonus_drawn": maxi(0, deck.hand.size() - hand_before - hand_size),
		"first_hit_reduction": first_hit_reduction, "acolyte_empowered": intent.get("empowered", false),
	}
	next_draw = 0
	next_energy = 0
	attacked = false
	empower = 0
	reserve = 0

func event_energy(turn: int) -> int:
	return scheduled_energy[turn - 1] if turn > 0 and turn <= scheduled_energy.size() else 0

func energy_for_turn(turn: int) -> int:
	return maxi(0, player.energy_max + next_energy + event_energy(turn))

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

func apply_effects(effects: Dictionary) -> Dictionary:
	var report := {}
	if effects.has("damage"):
		report.attack = attack(effects)
	player.add_block(effects.get("block", 0))
	empower += int(effects.get("empower", 0))
	var previous_draw := mini(next_draw, draw_limit)
	reserve = maxi(reserve, effects.get("reserve", 0))
	next_draw += int(effects.get("next_draw", 0))
	if not attacked:
		next_draw += int(effects.get("draw_without_attacks", 0))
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
	if not seal_broken_this_round:
		hp = maxi(0, hp - maxi(0, damage - block))
	block = maxi(0, block - damage)
	if hp == 0 and seal:
		seal = false
		seal_broken_this_round = true
		hp = 1
		add_corruption_cards(1)
	report.blocked = block_before - block
	report.hp_lost = hp_before - hp
	if observe_metrics:
		report.overkill = 0 if report.immune else maxi(0, damage - int(report.blocked) - hp_before)
		report.phase_prevented = int(seal_broken_this_round and not report.immune)
	return report

func attack_damage(effects: Dictionary, bonus: int, enemy_block: int, hero_block: int) -> int:
	return damage_breakdown(effects, bonus, enemy_block, hero_block).damage

func damage_breakdown(effects: Dictionary, bonus: int, enemy_block: int, hero_block: int) -> Dictionary:
	var vs_block := int(effects.get("vs_block", 0)) if enemy_block > 0 else 0
	var oath_block := int(effects.get("with_oath_block", 0)) if hero_block > 0 and carry > 0 else 0
	return {
		"damage": maxi(0, int(effects.damage) + bonus + attack_modifier + vs_block + oath_block),
		"empower": bonus, "modifier": attack_modifier, "vs_block": vs_block, "oath_block": oath_block,
	}

func add_corruption_cards(count: int) -> void:
	for unused in count:
		collection.append(CORRUPTION)
		deck.discard_pile.append(CORRUPTION)

func incoming_damage() -> int:
	var damage := 0
	for hit in intent.hit_damage:
		damage += int(hit)
	return damage

func end_turn() -> void:
	var result := TurnResult.new()
	result.number = round_number
	result.intent_slot = intent_slot
	result.start_effects = turn_start
	var enemy_hp_before := hp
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
	result.enemy_hp_lost = enemy_hp_before - hp
	result.enemy_block_used = enemy_block_before - block
	result.seal_broken = seal_broken_this_round
	result.unused_empower = empower
	prepared.clear()
	deck.discard_pile.append_array(deck.hand)
	deck.hand.clear()
	block = 0
	var hits := EnemyIntent.strike(intent, player)
	first_hit_reduction = 0
	result.hero_hp_lost = hits.lost
	result.hero_block_used = hits.blocked
	result.hero_block_broken = hits.broken
	result.block_breach = hits.breach
	if observe_metrics:
		result.metrics.block_after_response = player.block
	if player.hp > 0:
		block = intent.block
		result.enemy_block_gained = block
		apply_enemy_aftereffects(hits.lost, result)
	result.continues = player.hp > 0 and hp > 0
	if result.continues:
		player.block = mini(carry, player.block) if player.energy > 0 else 0
		result.hero_block_carried = player.block
	else:
		player.block = 0
		next_draw = 0
		next_energy = 0
	player.end_turn()
	previous_attacked = attacked
	result.corruption_gained = collection.size() - cards_before
	if observe_metrics:
		result.metrics.hero_hp_after = player.hp
		result.metrics.enemy_hp_after = hp
	turn_history.append(result)

func resolve_prepared(result: TurnResult) -> void:
	for id in prepared:
		if Registry.get_card(id).card_type == "attack":
			attacked = true
			break
	for index in prepared.size():
		var id := prepared[index]
		var model := Registry.get_card(id)
		var before_block := player.block
		var before_draw := next_draw
		var before_reserve := reserve
		var report := apply_effects(model.effects)
		report.id = id
		if observe_metrics:
			report.energy = int(model.cost)
			report.block = player.block - before_block
			report.corruption = int(model.effects.get("corruption", 0))
			report.draw_requested = next_draw - before_draw
			report.step_planned = 0 if attacked else reserve - before_reserve
			report.empower = int(model.effects.get("empower", 0))
		if report.has("attack"):
			var attack_report: Dictionary = report.attack
			attack_report.index = index
			attack_report.id = id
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
