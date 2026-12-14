extends Node
class_name RegistryService

var player_archetypes_by_id: Dictionary
var character_options: Array[Dictionary] = []
var cards_by_id: Dictionary
var enemies_by_id: Dictionary
var events_by_id: Dictionary
var oaths_by_id: Dictionary
var rewards_by_id: Dictionary
var dungeons_by_id: Dictionary
var difficulty_profiles: Dictionary
var error := ""

func read_object(path: String) -> Dictionary:
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not value is Dictionary or value.is_empty():
		error = "Помилка JSON · " + path
		return {}
	return value

func load_all() -> bool:
	error = ""
	var pack := {}
	for group in ["cards", "enemies", "events", "oaths", "rewards"]:
		var path := "res://game/data/content/%s.json" % group
		pack[group] = read_object(path)
		if not error.is_empty():
			return false
		for key in pack[group]:
			var item = pack[group][key]
			if not item is Dictionary or item.get("id") != key or not item.has("name"):
				error = "%s · %s · id/name" % [path, key]
				return false
	var heroes := read_object("res://game/data/archetypes/player_archetypes.json")
	if not error.is_empty():
		return false
	var level := read_object("res://game/data/dungeons/dungeon_demo_v13_1.json")
	if not error.is_empty():
		return false
	var profiles := read_object("res://game/data/difficulty/demo_profiles.json")
	if not error.is_empty():
		return false
	error = ContentCheck.validate_f(pack, heroes, level, profiles)
	if not error.is_empty():
		return false
	var archetypes_by_id := {}
	for hero in heroes.archetypes:
		archetypes_by_id[hero.id] = hero
	var selection := read_object("res://game/data/archetypes/character_selection.json")
	if not error.is_empty():
		return false
	var selection_error := CharacterCatalog.validate(selection, archetypes_by_id)
	if not selection_error.is_empty():
		error = "character_selection.json · " + selection_error
		return false
	player_archetypes_by_id = archetypes_by_id
	character_options.assign(selection.characters)
	cards_by_id = pack.cards
	enemies_by_id = pack.enemies
	events_by_id = pack.events
	oaths_by_id = pack.oaths
	rewards_by_id = pack.rewards
	dungeons_by_id = {level.dungeon_id: level}
	difficulty_profiles = profiles
	return true

func get_player_archetype(id: String) -> Dictionary:
	return player_archetypes_by_id.get(id, {})

func has_player_archetype(id: String) -> bool:
	return player_archetypes_by_id.has(id)

func is_character_available_in_demo(id: String) -> bool:
	if not has_player_archetype(id):
		return false
	for entry: Dictionary in character_options:
		if entry.id == id:
			return entry.available_in_demo
	return false

func get_card(id: String) -> Dictionary:
	return cards_by_id.get(id, {})

func has_card(id: String) -> bool:
	return cards_by_id.has(id)

func get_oath(id: String) -> Dictionary:
	return oaths_by_id.get(id, {})

func has_oath(id: String) -> bool:
	return oaths_by_id.has(id)

func get_enemy(id: String) -> Dictionary:
	return enemies_by_id.get(id, {})

func has_enemy(id: String) -> bool:
	return enemies_by_id.has(id)

func get_event(id: String) -> Dictionary:
	return events_by_id.get(id, {})

func has_event(id: String) -> bool:
	return events_by_id.has(id)

func get_reward(id: String) -> Dictionary:
	return rewards_by_id.get(id, {})

func has_reward(id: String) -> bool:
	return rewards_by_id.has(id)

func get_dungeon(id: String) -> Dictionary:
	return dungeons_by_id.get(id, {})

func has_dungeon(id: String) -> bool:
	return dungeons_by_id.has(id)
