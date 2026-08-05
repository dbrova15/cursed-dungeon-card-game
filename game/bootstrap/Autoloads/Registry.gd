extends Node
class_name RegistryService

# =========================
# === Storage
# =========================

var player_archetypes_by_id: Dictionary = {}
var cards_by_id: Dictionary = {}
var oaths_by_id: Dictionary = {}
var enemies_by_id: Dictionary = {}
var events_by_id: Dictionary = {}
var rewards_by_id: Dictionary = {}
var dungeons_by_id: Dictionary = {}

# =========================
# === Public Load API
# =========================

#res://game/data/archetypes/player_archetypes.json
#res://game/data/content/cards.json
#res://game/data/content/oaths.json
#res://game/data/content/enemies.json
#res://game/data/content/events.json
#res://game/data/content/rewards.json
#res://game/data/dungeons/dungeon_demo_v1.json


func load_all() -> bool:
	
	player_archetypes_by_id.clear()
	cards_by_id.clear()
	oaths_by_id.clear()
	enemies_by_id.clear()
	events_by_id.clear()
	rewards_by_id.clear()
	dungeons_by_id.clear()

	var ok := true
	
	ok = ok and _load_player_archetypes("res://game/data/archetypes/player_archetypes.json")
	ok = ok and _load_cards("res://game/data/content/cards.json")
	ok = ok and _load_oaths("res://game/data/content/oaths.json")
	ok = ok and _load_enemies("res://game/data/content/enemies.json")
	ok = ok and _load_events("res://game/data/content/events.json")
	ok = ok and _load_rewards("res://game/data/content/rewards.json")
	ok = ok and _load_dungeon("res://game/data/dungeons/dungeon_demo_v1.json")
	
	if ok:
		print("Registry: Loaded OK | archetypes=%d cards=%d oaths=%d enemies=%d events=%d rewards=%d dungeons=%d"
			% [player_archetypes_by_id.size(), cards_by_id.size(), oaths_by_id.size(),
			   enemies_by_id.size(), events_by_id.size(), rewards_by_id.size(), dungeons_by_id.size()])
	else:
		push_error("Registry: Load failed")
		print("Registry: Partial load | archetypes=%d cards=%d oaths=%d enemies=%d events=%d rewards=%d dungeons=%d"
			% [player_archetypes_by_id.size(), cards_by_id.size(), oaths_by_id.size(),
			   enemies_by_id.size(), events_by_id.size(), rewards_by_id.size(), dungeons_by_id.size()])

	return ok


# =========================
# === Archetypes
# =========================

func get_player_archetype(id: String) -> Dictionary:
	return player_archetypes_by_id.get(id, {})

func has_player_archetype(id: String) -> bool:
	return player_archetypes_by_id.has(id)

func _load_player_archetypes(path: String) -> bool:

	var data := _load_json(path)
	if data.is_empty():
		return false
	
	var list: Array = data.get("archetypes", [])
	for entry in list:
		var id := str(entry.get("id", ""))
		if id != "":
			player_archetypes_by_id[id] = entry
	
	return true


# =========================
# === Cards
# =========================

func get_card(id: String) -> Dictionary:
	return cards_by_id.get(id, {})

func has_card(id: String) -> bool:
	return cards_by_id.has(id)

func _load_cards(path: String) -> bool:
	var data = _load_json(path)
	if data.is_empty():
		return false
	
	var list: Array = data.get("cards", [])
	for entry in list:
		var id := str(entry.get("id", ""))
		if id != "":
			cards_by_id[id] = entry
	
	return true


# =========================
# === Oaths
# =========================

func get_oath(id: String) -> Dictionary:
	return oaths_by_id.get(id, {})

func has_oath(id: String) -> bool:
	return oaths_by_id.has(id)

func _load_oaths(path: String) -> bool:
	var data = _load_json(path)
	if data.is_empty():
		return false
	
	var list: Array = data.get("oaths", [])
	for entry in list:
		var id := str(entry.get("id", ""))
		if id != "":
			oaths_by_id[id] = entry
	
	return true

# =========================
# === Enemies
# =========================

func get_enemy(id: String) -> Dictionary:
	return enemies_by_id.get(id, {})
	
func has_enemy(id: String) -> bool:
	return enemies_by_id.has(id)

func _load_enemies(path: String) -> bool:
	var data = _load_json(path)
	if data.is_empty():
		return false
	
	var list: Array = data.get("enemies", [])
	for entry in list:
		var id := str(entry.get("id", ""))
		if id != "":
			enemies_by_id[id] = entry
	
	return true


# =========================
# === Events
# =========================

func get_event(id: String) -> Dictionary:
	return events_by_id.get(id, {})
	
func has_event(id: String) -> bool:
	return events_by_id.has(id)

func _load_events(path: String) -> bool:
	var data = _load_json(path)
	if data.is_empty():
		return false
	
	var list: Array = data.get("events", [])
	for entry in list:
		var id := str(entry.get("id", ""))
		if id != "":
			events_by_id[id] = entry
	
	return true
	
# =========================
# === Rewards
# =========================

func get_reward(id: String) -> Dictionary:
	return rewards_by_id.get(id, {})
	
func has_reward(id: String) -> bool:
	return rewards_by_id.has(id)

func _load_rewards(path: String) -> bool:
	var data = _load_json(path)
	if data.is_empty():
		return false
	
	var list: Array = data.get("rewards", [])
	for entry in list:
		var id := str(entry.get("id", ""))
		if id != "":
			rewards_by_id[id] = entry
	
	return true
	
# =========================
# === dungeon_demo_v1
# =========================

func get_dungeon(id: String) -> Dictionary:
	return dungeons_by_id.get(id, {})

func has_dungeon(id: String) -> bool:
	return dungeons_by_id.has(id)

func _load_dungeon(path: String) -> bool:
	var data := _load_json(path)
	if data.is_empty():
		return false

	var dungeon_id := str(data.get("dungeon_id", ""))
	if dungeon_id == "":
		push_error("Registry: dungeon missing dungeon_id in %s" % path)
		return false

	dungeons_by_id[dungeon_id] = data
	return true

# =========================
# === JSON Loader
# =========================

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Registry: File not found: %s" % path)
		return {}
	
	var file := FileAccess.open(path, FileAccess.READ)
	var text := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	var err := json.parse(text)
	
	if err != OK:
		push_error("Registry: JSON parse error in %s" % path)
		return {}
	
	return json.data
