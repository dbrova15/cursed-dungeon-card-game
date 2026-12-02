class_name DungeonBattle
extends RefCounted

class TurnResult:
	var number: int
	var enemy_hp_lost: int
	var hero_hp_lost: int
	var enemy_block_used: int
	var hero_block_used: int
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
var next_energy: int
var empower := 0
var reserve := 0
var attacked := false
var rng: RandomNumberGenerator
var collection: Array[String]
var turn_history: Array[TurnResult] = []

func _init(hero: PlayerState, cards: Array[String], foe: Dictionary, generator: RandomNumberGenerator, rules: Dictionary, carry_limit: int, modifier: int):
	player = hero
	player.reset_for_battle()
	collection = cards
	deck.draw_pile.assign(cards)
	enemy = foe
	hp = foe.hp
	seal = foe.seal
	rng = generator
	carry = carry_limit
	hand_size = rules.hand_size
	next_energy = modifier
	shuffle_draw()

func shuffle_draw() -> void:
	for i in range(deck.draw_pile.size()-1, 0, -1):
		var j := rng.randi_range(0,i)
		var card := deck.draw_pile[i]
		deck.draw_pile[i] = deck.draw_pile[j]
		deck.draw_pile[j] = card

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
	intent = enemy.actions[action]
	player.start_turn()
	player.energy = maxi(0, player.energy + next_energy)
	next_energy = 0
	attacked = false
	empower = 0
	reserve = 0
	draw(hand_size)

func mulligan(indices: Array) -> bool:
	if indices.size() > 2:
		return false
	var selected: Array[int] = []
	for i in indices:
		if not i is int or i < 0 or i >= deck.hand.size() or i in selected or deck.hand[i] == "corruption":
			return false
		selected.append(i)
	selected.sort()
	selected.reverse()
	var aside: Array[String] = []
	for i in selected:
		aside.append(deck.hand.pop_at(i))
	draw(aside.size())
	deck.discard_pile.append_array(aside)
	return true

func prepare(index: int) -> bool:
	if index < 0 or index >= deck.hand.size():
		return false
	var id := deck.hand[index]
	var card := Registry.get_card(id)
	if card.card_type == "corruption" or not player.can_pay_energy(card.cost):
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
		attacked = true
		var damage := int(effects.damage) + empower
		if block > 0:
			damage += int(effects.get("vs_block",0))
		empower = 0
		if not seal_broken_this_round:
			hp = maxi(0,hp - maxi(0,damage-block))
		block = maxi(0,block-damage)
		if hp == 0 and seal:
			seal = false
			seal_broken_this_round = true
			hp = 1
			add_corruption_cards(1)
	player.add_block(effects.get("block",0))
	empower += int(effects.get("empower",0))
	reserve = maxi(reserve,effects.get("reserve",0))

func add_corruption_cards(count: int) -> void:
	for i in count:
		collection.append("corruption")
		deck.discard_pile.append("corruption")

func intent_description() -> String:
	var text := "%d шкоди" % intent.damage
	if int(intent.hits) > 1:
		text += " × %d" % intent.hits
	if int(intent.block) > 0:
		text += " · +%d блоку" % intent.block
	if intent.has("energy_loss_on_hit"):
		text += "\nПри втраті HP: −%d ЕН" % intent.energy_loss_on_hit
	if intent.has("corruption_after_seal") and not seal:
		text += "\nСкверна у скид · +%d" % intent.corruption_after_seal
	return text

func end_turn() -> void:
	var result := TurnResult.new()
	result.number = round_number
	var enemy_hp_before := hp
	var enemy_block_before := block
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
	var hp_before := player.hp
	var block_before := player.block
	for hit in int(intent.hits):
		player.take_damage(intent.damage)
		if player.hp == 0:
			break
	result.hero_hp_lost = hp_before - player.hp
	result.hero_block_used = block_before - player.block
	turn_history.append(result)
	if player.hp == 0:
		return
	block = intent.block
	player.block = mini(carry,player.block) if player.energy > 0 else 0
	next_energy = 0 if attacked else reserve
	if player.hp < hp_before:
		next_energy -= int(intent.get("energy_loss_on_hit", 0))
	if not seal and not seal_broken_this_round:
		add_corruption_cards(int(intent.get("corruption_after_seal", 0)))
	player.end_turn()
