class_name DungeonBattle
extends RefCounted

const CORRUPTION := "corruption"

class TurnResult:
	var number: int
	var enemy_hp_lost: int
	var hero_hp_lost: int
	var enemy_block_used: int
	var hero_block_used: int
	var hero_block_broken: int
	var block_breach: bool
	var corruption_gained: int
	var seal_broken: bool

var player: PlayerState
var deck := DeckState.new()
var prepared: Array[String] = []
var enemy: Dictionary
var hp: int
var block := 0
var seal := false
var seal_broken_this_round := false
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
	seal_broken_this_round = false
	intent = EnemyIntent.snapshot(enemy.actions[action], first_hit_reduction, round_number > 1 and not previous_attacked, seal)
	player.start_turn()
	var scheduled := scheduled_energy[round_number - 1] if round_number <= scheduled_energy.size() else 0
	player.energy = maxi(0, player.energy + next_energy + scheduled)
	draw(hand_size + mini(next_draw, draw_limit))
	next_draw = 0
	next_energy = 0
	attacked = false
	empower = 0
	reserve = 0

func mulligan_preview(indices: Array) -> Dictionary:
	if round_number != 1 or mulligan_closed:
		return {"cost":0, "reason":"Стартову заміну вже завершено."}
	if indices.size() > mini(mulligan_limit, deck.draw_pile.size() + deck.discard_pile.size()):
		return {"cost":0, "reason":"Бракує карт для заміни або досягнуто ліміту."}
	var seen := {}
	var corruption := 0
	for index in indices:
		if not index is int or index < 0 or index >= deck.hand.size() or seen.has(index):
			return {"cost":0, "reason":"Некоректний вибір карт."}
		seen[index] = true
		corruption += int(deck.hand[index] == CORRUPTION)
	var cost := (maxi(0, indices.size() - corruption - mulligan_free) + corruption) * mulligan_hp_cost
	return {"cost":cost, "reason":"Після заміни має залишитися щонайменше 1 HP." if cost >= player.hp else ""}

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

func apply_effects(effects: Dictionary) -> void:
	if effects.has("damage"):
		attack(effects)
	player.add_block(effects.get("block", 0))
	empower += int(effects.get("empower", 0))
	reserve = maxi(reserve, effects.get("reserve", 0))
	next_draw += int(effects.get("next_draw", 0))
	if not attacked:
		next_draw += int(effects.get("draw_without_attacks", 0))
	add_corruption_cards(effects.get("corruption", 0))

func attack(effects: Dictionary) -> void:
	var damage := attack_damage(effects, empower, block, player.block)
	empower = 0
	if not seal_broken_this_round:
		hp = maxi(0, hp - maxi(0, damage - block))
	block = maxi(0, block - damage)
	if hp == 0 and seal:
		seal = false
		seal_broken_this_round = true
		hp = 1
		add_corruption_cards(1)

func attack_damage(effects: Dictionary, bonus: int, enemy_block: int, hero_block: int) -> int:
	var damage := int(effects.damage) + bonus + attack_modifier
	if enemy_block > 0:
		damage += int(effects.get("vs_block", 0))
	if hero_block > 0 and carry > 0:
		damage += int(effects.get("with_oath_block", 0))
	return maxi(0, damage)

func add_corruption_cards(count: int) -> void:
	for unused in count:
		collection.append(CORRUPTION)
		deck.discard_pile.append(CORRUPTION)

func intent_description() -> String:
	return EnemyIntent.describe(intent)

func incoming_damage() -> int:
	var damage := 0
	for hit in intent.hit_damage:
		damage += int(hit)
	return damage

func end_turn() -> void:
	var result := TurnResult.new()
	result.number = round_number
	var enemy_hp_before := hp
	var enemy_block_before := block
	var cards_before := collection.size()
	for id in prepared:
		if Registry.get_card(id).card_type == "attack":
			attacked = true
			break
	for id in prepared:
		apply_effects(Registry.get_card(id).effects)
		deck.discard_pile.append(id)
	result.enemy_hp_lost = enemy_hp_before - hp
	result.enemy_block_used = enemy_block_before - block
	result.seal_broken = seal_broken_this_round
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
	if player.hp > 0:
		block = intent.block
		apply_enemy_aftereffects(hits.lost)
	if player.hp > 0 and hp > 0:
		player.block = mini(carry, player.block) if player.energy > 0 else 0
	else:
		player.block = 0
		next_draw = 0
		next_energy = 0
	player.end_turn()
	previous_attacked = attacked
	result.corruption_gained = collection.size() - cards_before
	turn_history.append(result)

func apply_enemy_aftereffects(hp_lost: int) -> void:
	next_energy = 0 if attacked else reserve
	var corruption := int(intent.get("corruption_on_survival", 0)) + int(intent.get("corruption_after_seal", 0))
	if hp_lost > 0:
		next_energy -= int(intent.get("energy_loss_on_hit", 0))
		corruption += int(intent.get("corruption_on_hit", 0))
	if corruption > 0 and ignore_corruption:
		ignore_corruption = false
		corruption -= 1
	add_corruption_cards(corruption)
