extends RefCounted

# Порядки містять індекси початкової руки, незалежно від зсуву під час підготовки.
static func choose(battle: DungeonBattle, view: Dictionary, policy: RefCounted, budget: int, width: int) -> Dictionary:
	var best := evaluate(battle, view, policy, [], int(view.energy), 0)
	var queue: Array[Dictionary] = [best]
	var evaluated := 1
	var limited := false
	while not queue.is_empty() and evaluated < budget:
		var next: Array[Dictionary] = []
		for node in queue:
			var seen := {}
			for index in view.hand.size():
				var card: Dictionary = view.hand[index]
				if index in node.order or card.type == "corruption" or card.cost > node.energy or seen.has(card.id):
					continue
				if evaluated == budget:
					limited = true
					break
				seen[card.id] = true
				var order: Array = node.order + [index]
				var candidate := evaluate(battle, view, policy, order, int(node.energy) - int(card.cost), evaluated)
				evaluated += 1
				next.append(candidate)
				if higher(candidate, best):
					best = candidate
		next.sort_custom(higher)
		limited = limited or next.size() > width
		queue.assign(next.slice(0, width))
	return {"order": best.order, "forecast": best.forecast, "evaluated": evaluated,
		"limited": limited or (evaluated == budget and not queue.is_empty())}

static func evaluate(battle: DungeonBattle, view: Dictionary, policy: RefCounted, order: Array, energy: int, serial: int) -> Dictionary:
	var preview := BattlePreview.calculate(battle, order)
	var result := preview.result as DungeonBattle.TurnResult
	var future: Dictionary = preview.next_turn
	var forecast := {
		"damage": result.enemy_hp_lost, "hp_loss": result.hero_hp_lost,
		"continues": result.continues, "transition": result.seal_broken,
		"won": not result.continues and int(view.hp) > result.hero_hp_lost,
		"carry": result.hero_block_carried, "draw": int(future.get("bonus_draw", 0)),
		"step": result.step_energy if result.continues else 0,
		"pounce": result.pounce_loss if result.continues else 0, "blight": result.corruption_gained,
		"next_energy": int(future.get("energy", 0)), "next_hand": int(future.get("draw", 0)),
		"next_enemy_block": int(future.get("enemy_block", 0)), "energy_left": energy,
	}
	if preview.has("statuses") and policy.v13:
		forecast.statuses = preview.statuses
		forecast.preparation = preview.preparation
	return {"order": order, "energy": energy, "forecast": forecast,
		"score": policy.score(view, forecast), "serial": serial}

static func higher(left: Dictionary, right: Dictionary) -> bool:
	return left.score > right.score or (left.score == right.score and left.serial < right.serial)

static func adjusted_index(index: int, earlier: Array) -> int:
	var adjusted := index
	for prior: int in earlier:
		adjusted -= int(prior < index)
	return adjusted
