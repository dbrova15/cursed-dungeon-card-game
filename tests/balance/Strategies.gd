extends RefCounted

const EffectValue := preload("res://tests/balance/v13/EffectValue.gd")
const IDS := ["random", "aggressive", "defensive", "balanced", "tactical"]
const VERSIONS := {"random": 2, "aggressive": 2, "defensive": 2, "balanced": 2, "tactical": 2}
const V13_VERSIONS := {"random": 3, "aggressive": 3, "defensive": 3, "balanced": 3, "tactical": 3}
const WEIGHTS := {
	"random": {"damage": 1.0, "health": 1.0, "carry": 0.6, "draw": 0.8, "blight": 1.0, "risk": 0.20},
	"aggressive": {"damage": 1.8, "health": 0.75, "carry": 0.15, "draw": 1.15, "blight": 0.65, "risk": 0.52},
	"defensive": {"damage": 0.7, "health": 3.5, "carry": 1.65, "draw": 1.5, "blight": 1.35, "risk": 0.23},
	"balanced": {"damage": 1.1, "health": 1.85, "carry": 0.85, "draw": 1.35, "blight": 1.25, "risk": 0.33},
	"tactical": {"damage": 1.3, "health": 2.45, "carry": 1.05, "draw": 1.5, "blight": 1.65, "risk": 0.27},
}

var id: String
var weights: Dictionary
var rng := RandomNumberGenerator.new()
var v13: bool

func _init(strategy: String, run_seed: int, experimental := false) -> void:
	id = strategy
	v13 = experimental
	weights = WEIGHTS[id]
	rng.seed = run_seed ^ 50937213

func random_order(view: Dictionary) -> Array:
	var indices := range(view.hand.size())
	var energy := int(view.energy)
	var order := []
	for index: int in RouteGenerator.sample(indices, indices.size(), rng):
		var card: Dictionary = view.hand[index]
		if card.type != "corruption" and int(card.cost) <= energy and rng.randf() < 0.9:
			order.append(index)
			energy -= int(card.cost)
	return order

func score(view: Dictionary, forecast: Dictionary) -> float:
	var lethal := int(forecast.hp_loss) >= int(view.hp)
	var danger := 1.0 + (1.0 - float(view.hp) / float(view.hp_max)) * 0.65
	var damage_weight := float(weights.damage)
	if id == "defensive":
		damage_weight += minf(0.65, float(view.round) * 0.035)
	var value := float(forecast.damage) * damage_weight - float(forecast.hp_loss) * float(weights.health) * danger
	value -= float(forecast.blight) * float(weights.blight) * remaining_weight(view)
	value += 100.0 * int(forecast.won) + 10.0 * int(forecast.transition) - 1000.0 * int(lethal)
	value += float(forecast.carry) * float(weights.carry)
	value += float(forecast.draw) * float(weights.draw) + float(forecast.step) * 2.0 - float(forecast.pounce) * 1.8
	if id == "tactical" and forecast.continues:
		var usable_share := 1.0 - float(view.corruption) / float(maxi(1, view.deck_size))
		value += 0.45 * float(forecast.next_hand) * usable_share
		value += 0.75 * float(forecast.next_energy) - 0.25 * float(forecast.next_enemy_block)
	if v13 and forecast.continues and forecast.has("statuses"):
		value += EffectValue.future(view, forecast, weights)
	return value

func flee(view: Dictionary, forecast: Dictionary) -> bool:
	if not view.can_escape or (not forecast.is_empty() and forecast.won):
		return false
	var cost := float(view.escape_cost) * float(weights.blight) * remaining_weight(view)
	var health := float(view.hp)
	if id == "random":
		var danger := int(view.incoming)
		if v13:
			danger += int(view.get("hero_tick_due", 0))
		return view.enemy_hp > 6 and danger >= view.hp and health < 10.0 and rng.randf() < 0.32 / maxf(1.0, cost)
	if forecast.hp_loss >= view.hp:
		return true
	var danger := float(forecast.hp_loss) / health
	var enemy_left := float(view.enemy_hp - forecast.damage) / float(view.enemy_max)
	var deck_risk := 1.0 + float(view.corruption) / float(maxi(1, view.deck_size))
	return health <= 13.0 and danger * enemy_left * 10.0 > cost * deck_risk + float(weights.risk) * 8.0

func mulligan(view: Dictionary, options: Array[Dictionary]) -> Array:
	if id == "random":
		var sensible := options.filter(func(option: Dictionary) -> bool: return option.price <= int(view.hp) / 4)
		return sensible[rng.randi_range(0, sensible.size() - 1)].indices
	var replacement := 0.0
	for card_id: String in view.cards:
		replacement += hand_value(view.deck_models[card_id], view) * int(view.cards[card_id])
	replacement /= float(maxi(1, view.deck_size))
	var best := 0.0
	var choice: Array = []
	for option in options:
		var keep: Array = []
		var value := replacement * float(option.indices.size()) - float(option.price) * health_value(view)
		for index in view.hand.size():
			if index in option.indices:
				value -= hand_value(view.hand[index], view)
			else:
				keep.append(view.hand[index].id)
		value += hand_synergy(keep, view)
		if value > best:
			best = value
			choice = option.indices
	return choice

func option(view: Dictionary, options: Array[Dictionary]) -> Dictionary:
	if options.is_empty():
		return {}
	if id == "random" or not options.front().has("effect"):
		return options[rng.randi_range(0, options.size() - 1)]
	var picked: Dictionary = options.front()
	var best := -INF
	for candidate in options:
		var value := effect_value(view, candidate.effect)
		if value > best:
			best = value
			picked = candidate
	return picked

func target(view: Dictionary, targets: Array[Dictionary]) -> Array:
	if targets.is_empty():
		return []
	if id == "random":
		return [targets[rng.randi_range(0, targets.size() - 1)].index]
	var best := INF
	var picked: Dictionary = targets.front()
	for candidate in targets:
		var value := hand_value(candidate.card, view)
		if candidate.card.type == "corruption":
			value -= 12.0 * weights.blight
		if value < best:
			best = value
			picked = candidate
	return [picked.index]

func health_value(view: Dictionary) -> float:
	return float(weights.health) * (1.0 + (1.0 - float(view.hp) / float(view.hp_max)))

func remaining_weight(view: Dictionary) -> float:
	return 0.6 + 0.7 * float(view.rooms - view.room) / float(view.rooms)

func hand_value(card: Dictionary, view: Dictionary) -> float:
	if card.type == "corruption":
		return -1.3
	var effects: Dictionary = card.effects
	var value := float(effects.get("damage", 0)) * float(weights.damage) * 0.36
	value += float(mini(int(effects.get("strip_enemy_block", 0)), int(view.get("enemy_block", 2)))) * float(weights.damage) * 0.36
	var block_need := 1.0 + minf(1.0, float(view.get("incoming", 7)) / 15.0)
	value += float(effects.get("block", 0)) * weights.health * 0.23 * block_need
	value += float(effects.get("empower", 0)) * weights.damage * 0.23
	value += float(effects.get("reserve", 0)) * weights.carry
	value += float(effects.get("next_draw", 0)) * weights.draw * 0.55
	value += float(effects.get("draw_without_attacks", 0)) * weights.draw * 0.4
	value -= float(effects.get("corruption", 0)) * weights.blight
	if v13:
		value += EffectValue.hand(effects, view, weights)
	return value - float(card.cost) * (1.0 if int(view.get("energy", 3)) <= 2 else 0.6)

func hand_synergy(keep: Array, view: Dictionary) -> float:
	var value := 0.0
	if "vow" in keep and ("strike" in keep or "lunge" in keep or "oath_strike" in keep):
		value += 1.2 * weights.damage
	if "guarded_step" in keep and "restrained_step" in keep:
		value += weights.carry
	if int(view.energy) <= 2:
		value *= 0.65
	return value

func effect_value(view: Dictionary, effect: Dictionary) -> float:
	var value := (float(effect.get("heal", 0)) - float(effect.hp_cost)) * health_value(view)
	value -= float(effect.corruption) * weights.blight * 3.0 * remaining_weight(view)
	value += float(effect.get("remove_count", 0)) * weights.blight * (2.0 + 10.0 * float(view.corruption) / float(view.deck_size))
	value += float(effect.get("first_hit_reduction", 0)) * remaining_weight(view) * weights.health
	value += float(effect.get("energy_first", 0) + effect.get("energy_second", 0)) * 2.2
	value += float(effect.get("attack_modifier", 0)) * weights.damage * 1.8
	value += 4.5 * int(effect.has("reward"))
	value += (4.0 * float(weights.risk) - 2.5) * int(effect.has("encounter"))
	if effect.has("gained_card"):
		var gained: Dictionary = effect.gained_card
		var scarcity := float(view.defenses - view.attacks) / float(view.deck_size)
		value += (hand_value(gained, view) + (scarcity if gained.type == "attack" else -scarcity)) * remaining_weight(view)
	elif effect.get("remove", "") == "any" and view.corruption > 0:
		value += weights.blight * 3.25
	elif not effect.targets.is_empty() and effect.get("remove", "") == "ordinary":
		value += 0.5
	return value
