class_name ContentCheck
extends RefCounted

static func validate(pack: Dictionary, heroes: Dictionary, level: Dictionary) -> String:
	for key in pack.cards:
		var c: Dictionary = pack.cards[key]
		if not c.has_all(["cost","effects","description","card_type"]) or not c.effects is Dictionary:
			return "cards.json · %s · cost/effects/description/card_type" % key
		for effect in c.effects:
			if effect not in ["damage","vs_block","block","empower","reserve"] or not number(c.effects[effect]):
				return "cards.json · %s · effects.%s" % [key, effect]
		if not number(c.cost) or c.card_type not in ["attack","skill","corruption"]:
			return "cards.json · %s · cost/card_type" % key
	for key in pack.enemies:
		var e: Dictionary = pack.enemies[key]
		if not e.has_all(["hp","seal","actions"]) or not number(e.hp,1) or not e.actions is Array or e.actions.size() != 3:
			return "enemies.json · %s · hp/seal/actions" % key
		for action in e.actions:
			if not action is Dictionary or not action.get("name") is String or action.name.is_empty() or not number(action.get("damage")) or not number(action.get("hits"),1) or not number(action.get("block")):
				return "enemies.json · %s · actions" % key
			for effect in ["energy_loss_on_hit", "corruption_after_seal"]:
				if not number(action.get(effect, 0)):
					return "enemies.json · %s · %s" % [key, effect]
	var found := false
	if not heroes.get("archetypes") is Array:
		return "player_archetypes.json · archetypes"
	for h in heroes.archetypes:
		if not h is Dictionary or not h.has_all(["id","starting_oath","starting_deck","base_stats"]) or not pack.oaths.has(h.starting_oath):
			return "player_archetypes.json · id/starting_oath/starting_deck/base_stats"
		if not h.base_stats is Dictionary or not number(h.base_stats.get("hp"),1) or not number(h.base_stats.get("energy_per_turn"),1) or not h.starting_deck is Array or h.starting_deck.is_empty():
			return "player_archetypes.json · %s · base_stats/starting_deck" % h.id
		for entry in h.starting_deck:
			if not entry is Dictionary or not pack.cards.has(entry.get("card_id")) or not number(entry.get("count"),1):
				return "player_archetypes.json · %s · starting_deck %s" % [h.id,entry]
		found = found or h.id == "oathbearer"
	if not found or not pack.cards.has("corruption"):
		return "player_archetypes.json / cards.json · oathbearer/corruption"
	for key in pack.oaths:
		if not number(pack.oaths[key].get("carry")):
			return "oaths.json · %s · carry" % key
	if level.get("dungeon_id") != "cursed_dungeon" or not level.get("encounters") is Array or level.encounters.size()!=5 or not level.get("rooms") is Array or level.rooms.size()!=5:
		return "dungeon_demo_v1.json · dungeon_id/rooms/encounters"
	for i in [0,1,2,4]:
		if not pack.enemies.has(level.encounters[i]):
			return "dungeon_demo_v1.json · encounters · %s" % level.encounters[i]
	if not number(level.get("hand_size"),1) or not number(level.get("escape_cost")) or not number(level.get("split"),1) or level.split >= 6:
		return "dungeon_demo_v1.json · hand_size/escape_cost/split"
	if not level.get("rewards") is Array or level.rewards.is_empty():
		return "dungeon_demo_v1.json · rewards"
	for key in level.rewards:
		var reward: Dictionary = pack.rewards.get(key,{})
		if not pack.cards.has(reward.get("card")) and not number(reward.get("heal"),1):
			return "rewards.json · %s · card/heal" % key
	var corridor: Dictionary = pack.events.get("corridor",{})
	if not pack.enemies.has(corridor.get("enemy")) or not number(corridor.get("corruption")) or not number(corridor.get("bonus")) or not number(corridor.get("penalty"),-3):
		return "events.json · corridor · enemy/corruption/bonus/penalty"
	if not number(pack.events.get("temple",{}).get("price"),1):
		return "events.json · temple · price"
	return ""

static func number(value: Variant, minimum := 0) -> bool:
	return (value is float or value is int) and int(value) == value and value >= minimum
