extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Lessons := preload("res://game/run/TutorialLessons.gd")
const ROUTE_PATH := "res://game/data/dungeons/tutorial_route.json"
const MAP_PATH := "res://game/data/dungeons/tutorial_maze.json"
const GUARD_CARD := "defend"
const GUARD_LESSON := "enemy_rotting_guard"
const WAVE_LESSON := "enemy_catacomb_whisper"
const OATH_HALL := "oath_hall"

static func load_lessons(dungeon: Dictionary, available: Array[String]) -> Dictionary:
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROUTE_PATH))
	if not source is Array or source.is_empty():
		return {}
	var lessons := {}
	for entry in source:
		if not entry is Dictionary or not entry.get("id") is String or lessons.has(entry.id):
			return {}
		match entry.get("kind", ""):
			"event":
				if Registry.get_event(entry.id).is_empty() \
						or (entry.id == Lessons.DIARY and not valid_rewards(entry, dungeon)):
					return {}
			"battle":
				if not valid_turns(entry, available, dungeon) or not valid_rewards(entry, dungeon):
					return {}
			_:
				return {}
		lessons[entry.id] = entry
	return lessons

static func load_map(dungeon: Dictionary, lessons: Dictionary) -> Dictionary:
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	return build_map(source, dungeon.maze, lessons) if source is Dictionary else {}

static func build_map(source: Dictionary, limits: Dictionary, lessons: Dictionary) -> Dictionary:
	var entrance := read_cell(source.get("entrance"), limits)
	var entries: Variant = source.get("steps")
	var encounters := [GUARD_LESSON, Lessons.DIARY, OATH_HALL, WAVE_LESSON, ""]
	if entrance.x < 0 or not entries is Array or entries.size() != encounters.size():
		return {}
	var level := Level.new()
	level.entrance_id = level.add_room(entrance, Level.ENTRANCE)
	var links := {level.entrance_id: []}
	var rooms := {}
	var guard_id := ""
	var revisit := {}
	var previous := entrance
	for index in entries.size():
		var step := read_step(entries[index], limits)
		if step.is_empty() or (step.cell - previous).length_squared() != 1:
			return {}
		if step.encounter != encounters[index]:
			return {}
		var id: String = step.room
		if index == 0:
			guard_id = id
		if index == entries.size() - 1:
			if id != guard_id or step.face not in [1, 2, 3]:
				return {}
			revisit = step
		else:
			if links.has(id) or not add_room(level, step, lessons):
				return {}
			links[id] = []
			rooms[id] = step
		level.connect_cells(previous, step.cell)
		var previous_id := Level.room_id(previous)
		links[previous_id].append(id)
		links[id].append(previous_id)
		previous = step.cell
	return {"level": level, "links": links, "rooms": rooms, "revisit": revisit,
		"level_seed": 0, "encounter_seed": 0,
		"metrics": {"rooms": level.rooms.size()}, "attempts": 1, "rejected": {}, "fallback": false}

static func add_room(level: Level, step: Dictionary, lessons: Dictionary) -> bool:
	var kind := Level.type_for_roll(step.face)
	if step.encounter == OATH_HALL:
		if step.face != 6 or lessons.get(OATH_HALL, {}).get("kind") != "event":
			return false
	elif step.encounter == Lessons.DIARY:
		if step.face != 5 or lessons.get(Lessons.DIARY, {}).get("kind") != "event":
			return false
	elif step.face < 1 or kind != Level.ENEMY or lessons.get(step.encounter, {}).get("kind") != "battle":
		return false
	level.add_room(step.cell, kind, step.face)
	return true

static func read_step(entry: Variant, limits: Dictionary) -> Dictionary:
	if (not entry is Dictionary or not entry.get("encounter") is String
			or not entry.get("hint") is String or entry.hint.is_empty()
			or not valid_index(entry.get("face"), 7)):
		return {}
	var cell := read_cell(entry.get("cell"), limits)
	if cell.x < 0:
		return {}
	return {"room": Level.room_id(cell), "cell": cell, "face": int(entry.face),
		"encounter": entry.encounter, "hint": entry.hint}

static func read_cell(value: Variant, limits: Dictionary) -> Vector2i:
	if (not value is Array or value.size() != 2 or not valid_index(value[0], int(limits.grid_width))
			or not valid_index(value[1], int(limits.grid_height))):
		return Vector2i(-1, -1)
	return Vector2i(int(value[0]), int(value[1]))

static func valid_index(value: Variant, limit: int) -> bool:
	return (value is int or value is float) and value >= 0 and value < limit and value == floorf(value)

static func valid_turns(entry: Dictionary, available: Array[String], dungeon: Dictionary) -> bool:
	var enemy := Registry.get_enemy(entry.id)
	var turns: Variant = entry.get("turns")
	if enemy.is_empty() or not valid_index(entry.get("start_hp"), int(enemy.hp) + 1) or entry.start_hp < 1 \
			or not turns is Array or turns.is_empty() \
			or not valid_index(entry.get("guided_turns"), turns.size() + 1):
		return false
	var last_face := 0
	var streak := 0
	for turn in turns:
		if not turn is Dictionary or not turn.has_all(["face", "hand"]) or not valid_cards(turn.hand):
			return false
		if not valid_index(turn.face, enemy.actions.size() + 1) or turn.face < 1:
			return false
		streak = streak + 1 if last_face == int(turn.face) else 1
		if streak > DungeonRun.MAX_INTENT_STREAK:
			return false
		last_face = int(turn.face)
		if turn.hand.size() != int(dungeon.hand_size) or not can_supply(turn.hand, available):
			return false
	if not entry.has("opening_replacements"):
		return true
	var replacements: Variant = entry.opening_replacements
	return valid_cards(replacements) and replacements.size() >= mini(dungeon.mulligan_limit, dungeon.hand_size) \
		and can_supply(turns[0].hand + replacements, available)

static func valid_rewards(entry: Dictionary, dungeon: Dictionary) -> bool:
	var ids: Variant = entry.get("rewards")
	if not ids is Array or ids.size() != int(dungeon.reward_choices):
		return false
	var seen := {}
	for id: Variant in ids:
		if not id is String or seen.has(id):
			return false
		var reward := Registry.get_reward(id)
		if reward.is_empty() or reward.effects.has("remove"):
			return false
		seen[id] = true
	return true

static func valid_cards(ids: Variant) -> bool:
	return ids is Array and ids.all(func(id: Variant) -> bool:
		return id is String and not Registry.get_card(id).is_empty())

static func can_supply(ids: Array, available: Array[String]) -> bool:
	var remaining := available.duplicate()
	for id: String in ids:
		var index := remaining.find(id)
		if index < 0:
			return false
		remaining.remove_at(index)
	return true
