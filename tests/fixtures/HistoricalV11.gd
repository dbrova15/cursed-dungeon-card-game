extends RefCounted

const ROOT := "res://tests/fixtures/v11/"

static func install() -> bool:
	var archive := {}
	for table in ["cards", "enemies", "rewards"]:
		archive[table] = Registry.read_object(ROOT + table + ".json")
	var level := Registry.read_object(ROOT + "dungeon_demo_v11.json")
	var events := {}
	for id in level.events:
		events[id] = Registry.get_event(id)
	var pack := archive.merged({"events": events, "oaths": Registry.oaths_by_id})
	var heroes := Registry.read_object("res://game/data/archetypes/player_archetypes.json")
	var error := ContentCheck.validate(pack, heroes, level, Registry.difficulty_profiles)
	if not error.is_empty():
		push_error(error)
		return false
	Registry.cards_by_id = archive.cards
	Registry.enemies_by_id = archive.enemies
	Registry.rewards_by_id = archive.rewards
	Registry.events_by_id = events
	Registry.dungeons_by_id = {level.dungeon_id: level}
	return true
