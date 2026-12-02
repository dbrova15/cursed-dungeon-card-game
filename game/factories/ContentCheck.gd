class_name ContentCheck
extends RefCounted

const PROFILES := ["easy", "normal", "hardcore"]
const CARD_EFFECTS := ["damage", "vs_block", "block", "empower", "reserve", "with_oath_block",
	"draw_without_attacks", "next_draw", "corruption"]
const ENEMY_NUMBERS := ["damage", "block", "energy_loss_on_hit", "corruption_after_seal",
	"damage_after_seal", "damage_after_no_attack", "corruption_on_survival", "corruption_on_hit"]
const EVENT_EFFECTS := ["hp_cost", "remove", "remove_max", "corruption", "hardcore_corruption",
	"heal", "energy_first", "energy_second", "attack_modifier", "encounter", "reward"]
const INSTANT_EFFECTS := ["hp_cost", "remove", "remove_max", "corruption", "heal"]

static func validate(pack: Dictionary, heroes: Dictionary, level: Dictionary, profiles: Dictionary) -> String:
	for group in ["cards", "enemies", "events", "rewards", "oaths"]:
		if not pack.get(group) is Dictionary:
			return group + ".json · очікується об’єкт"
		for id in pack[group]:
			var item: Variant = pack[group][id]
			if not item is Dictionary or item.get("id") != id or not nonempty_string(item.get("name")):
				return "%s.json · %s · id/name" % [group, id]
			var field := item_error(group, item, pack.cards)
			if not field.is_empty():
				return "%s.json · %s · %s" % [group, id, field]
	var hero_error := validate_heroes(heroes, pack)
	if not hero_error.is_empty():
		return "player_archetypes.json · " + hero_error
	var profile_error := validate_profiles(profiles)
	if not profile_error.is_empty():
		return "demo_profiles.json · " + profile_error
	var level_error := validate_level(level, pack)
	if not level_error.is_empty():
		return "dungeon_demo_v11.json · " + level_error
	return ""

static func item_error(group: String, item: Dictionary, cards: Dictionary) -> String:
	match group:
		"cards":
			if not number(item.get("cost")) or item.get("card_type") not in ["attack","skill","corruption"]:
				return "cost/card_type"
			if not nonempty_string(item.get("description")) or not item.get("effects") is Dictionary:
				return "description/effects"
			for effect in item.effects:
				if effect not in CARD_EFFECTS or not number(item.effects[effect]):
					return "effects." + effect
			if item.card_type == "attack" and not item.effects.has("damage"):
				return "effects.damage"
			if item.card_type == "corruption" and not item.effects.is_empty():
				return "effects"
		"enemies": return enemy_error(item)
		"events": return event_error(item)
		"rewards": return reward_error(item, cards)
		"oaths":
			if not number(item.get("carry")):
				return "carry"
	return ""

static func enemy_error(enemy: Dictionary) -> String:
	if not number(enemy.get("hp"), 1) or not enemy.get("seal") is bool:
		return "hp/seal"
	for field in ["boss","ignore_first_corruption"]:
		if not enemy.get(field, false) is bool:
			return field
	if not number(enemy.get("escape_extra", 0)):
		return "escape_extra"
	if not enemy.get("actions") is Array or enemy.actions.size() != 3:
		return "actions"
	for index in enemy.actions.size():
		var action: Variant = enemy.actions[index]
		var path := "actions.%d." % index
		if not action is Dictionary or not nonempty_string(action.get("name")):
			return path + "name"
		if not number(action.get("hits"), 1) or not action.has_all(["damage","block"]):
			return path + "hits/damage/block"
		for key in action:
			if key in ["name","hits"]:
				continue
			if key == "art_id" and nonempty_string(action[key]):
				continue
			if key == "break_block" and action[key] is bool and int(action.hits) == 2:
				continue
			if key not in ENEMY_NUMBERS or not number(action[key]):
				return path + key
	return ""

static func event_error(event: Dictionary) -> String:
	if not event.get("choices") is Dictionary or event.choices.size() < 2:
		return "choices"
	for id in event.choices:
		var choice: Variant = event.choices[id]
		if not choice is Dictionary or not nonempty_string(choice.get("name")) or not choice.get("effects") is Dictionary:
			return "choices." + id
		var problem := effect_error(choice.effects, EVENT_EFFECTS, true)
		if not problem.is_empty():
			return "choices.%s.effects.%s" % [id, problem]
	if not event.get("safe_only_easy", false) is bool:
		return "safe_only_easy"
	for key in ["forced","safe"]:
		if not event.choices.has(event.get(key)):
			return key
	if not event.choices[event.safe].effects.is_empty():
		return "safe"
	var force: Dictionary = event.choices[event.forced].effects
	if force.has("hp_cost") or force.has("remove") or event.has("fallback"):
		if not event.choices.has(event.get("fallback")) or event.fallback == event.forced:
			return "fallback"
		var fallback: Dictionary = event.choices[event.fallback].effects
		if fallback.has("hp_cost") or fallback.has("remove"):
			return "fallback.effects"
	if force.has("encounter") != (event.id == "corridor"):
		return "forced.effects.encounter"
	for id in event.choices:
		if id != event.forced and event.choices[id].effects.has("encounter"):
			return "choices.%s.effects.encounter" % id
	return ""

static func reward_error(reward: Dictionary, cards: Dictionary) -> String:
	if reward.get("tier") not in ["CORE","RISKY","BAD"] or not reward.get("effects") is Dictionary:
		return "tier/effects"
	var effects: Dictionary = reward.effects
	match reward.get("type"):
		"active":
			if effects.size() == 1 and cards.has(effects.get("card")) and effects.card not in ["guarded_step","corruption"]:
				return ""
		"passive":
			if effects.size() == 1 and number(effects.get("first_hit_reduction"), 1):
				return ""
		"instant":
			if not effects.is_empty():
				return effect_error(effects, INSTANT_EFFECTS, false)
	return "type/effects"

static func effect_error(effects: Dictionary, allowed: Array, event: bool) -> String:
	for key in effects:
		var value: Variant = effects[key]
		if key not in allowed:
			return key
		match key:
			"hp_cost":
				if not number(value, 1) and not (event and value is String and value == "difficulty"):
					return key
			"remove":
				if value not in ["any","ordinary","corruption"] or not effects.has("remove_max"):
					return key
			"remove_max":
				if not effects.has("remove") or not number(value, 1) or int(value) > 2:
					return key
			"attack_modifier":
				if not number(value, -1):
					return key
			"encounter", "reward":
				if value is not bool or not value or effects.has("encounter") and effects.has("reward"):
					return key
			_:
				if not number(value, 1):
					return key
	if effects.has("energy_second") and not effects.has("energy_first"):
		return "energy_first"
	return ""

static func validate_heroes(heroes: Dictionary, pack: Dictionary) -> String:
	if not heroes.get("archetypes") is Array:
		return "archetypes"
	var found := false
	for hero in heroes.archetypes:
		if not hero is Dictionary or not nonempty_string(hero.get("id")) or not pack.oaths.has(hero.get("starting_oath")):
			return "id/starting_oath"
		var stats: Variant = hero.get("base_stats")
		if not stats is Dictionary or not number(stats.get("hp"), 1) or not number(stats.get("energy_per_turn"), 1):
			return "%s · base_stats" % hero.id
		if not hero.get("starting_deck") is Array or hero.starting_deck.is_empty():
			return "%s · starting_deck" % hero.id
		for entry in hero.starting_deck:
			if not entry is Dictionary or not pack.cards.has(entry.get("card_id")) or not number(entry.get("count"), 1):
				return "%s · starting_deck %s" % [hero.id, entry]
		found = found or hero.id == "oathbearer"
	return "" if found and pack.cards.has("corruption") else "oathbearer/corruption"

static func validate_profiles(profiles: Dictionary) -> String:
	if profiles.size() != PROFILES.size():
		return "easy/normal/hardcore"
	for index in PROFILES.size():
		var id: String = PROFILES[index]
		var profile: Variant = profiles.get(id)
		if not profile is Dictionary or not nonempty_string(profile.get("name")):
			return id
		for key in ["event_hp_cost", "mulligan_hp_cost", "escape_corruption"]:
			if not number(profile.get(key), 1):
				return id + "." + key
		if not number(profile.get("risky_event_count")) or int(profile.risky_event_count) != index:
			return id + ".risky_event_count"
		if not profile.get("safe_event_exit_required") is bool or profile.safe_event_exit_required != (index == 0):
			return id + ".safe_event_exit_required"
	return ""

static func validate_level(level: Dictionary, pack: Dictionary) -> String:
	if level.get("dungeon_id") != "cursed_dungeon":
		return "dungeon_id"
	for key in ["hand_size","bonus_draw_limit","mulligan_limit","mulligan_free","reward_choices"]:
		if not number(level.get(key), 1):
			return key
	if level.hand_size != 5 or level.bonus_draw_limit != 2 or level.mulligan_limit != 5 or level.mulligan_free != 2 or level.reward_choices != 3:
		return "hand_size/bonus_draw_limit/mulligan_limit/mulligan_free/reward_choices"
	if not valid_pool(level.get("enemies"), pack.enemies, 5) or not pack.enemies.has(level.get("boss")):
		return "enemies/boss"
	if not pack.enemies[level.boss].get("boss", false):
		return "boss"
	for id in level.enemies:
		if pack.enemies[id].get("boss", false):
			return "enemies · " + id
	if not valid_pool(level.get("events"), pack.events, 7) or "corridor" not in level.events:
		return "events"
	if not valid_pool(level.get("rewards"), pack.rewards, 14) or "forbidden_ritual" not in level.rewards:
		return "rewards"
	var templates: Variant = level.get("room_templates")
	if not templates is Array or templates.size() != 4:
		return "room_templates"
	var seen := {}
	for template in templates:
		if not valid_template(template) or seen.has(template):
			return "room_templates · " + str(template)
		seen[template] = true
	return ""

static func valid_template(template: Variant) -> bool:
	return template is String and template.length() == 8 and template.begins_with("B") and template.ends_with("F") \
		and template.count("B") == 4 and template.count("E") == 3 and not template.contains("EE") \
		and RouteGenerator.longest_battle_streak(template) <= 2 and not RouteGenerator.corridor_slots(template).is_empty()

static func valid_pool(pool: Variant, entries: Dictionary, count: int) -> bool:
	if not pool is Array or pool.size() != count:
		return false
	var seen := {}
	for id in pool:
		if not id is String or not entries.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true

static func number(value: Variant, minimum := 0) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and int(value) == value and value >= minimum

static func nonempty_string(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()
