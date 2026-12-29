extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const ROUTE_PATH := "res://game/data/dungeons/tutorial_route.json"
const MAP_PATH := "res://game/data/dungeons/tutorial_maze.json"
const GUARD_CARD := "defend"
const GUARD_LESSON := "enemy_rotting_guard"
const WAVE_LESSON := "enemy_catacomb_whisper"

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
				if Registry.get_event(entry.id).is_empty():
					return {}
			"battle":
				var extra: Variant = entry.get("extra_cards", [])
				if not valid_cards(extra):
					return {}
				available.append_array(extra)
				if not valid_turns(entry, available, dungeon):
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
	var encounters := [GUARD_LESSON, limits.recovery_event_id, "temple", WAVE_LESSON, ""]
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
			if links.has(id) or not add_room(level, step, limits, lessons):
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

static func add_room(level: Level, step: Dictionary, limits: Dictionary, lessons: Dictionary) -> bool:
	var kind := Level.RECOVERY if step.face == 0 else Level.type_for_roll(step.face)
	if kind == Level.RECOVERY:
		if step.encounter != limits.recovery_event_id or lessons.get(step.encounter, {}).get("kind") != "event":
			return false
	elif kind == Level.ENEMY:
		if step.encounter not in [GUARD_LESSON, WAVE_LESSON] or lessons.get(step.encounter, {}).get("kind") != "battle":
			return false
	elif kind != Level.EVENT or step.encounter != "temple" or Registry.get_event(step.encounter).is_empty():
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
	var hp: Variant = entry.get("hp", enemy.get("hp", 0))
	if enemy.is_empty() or not (hp is float or hp is int) or int(hp) <= 0 \
			or not turns is Array or turns.is_empty():
		return false
	for turn in turns:
		if not turn is Dictionary or not turn.has_all(["face", "hand"]) or not valid_cards(turn.hand):
			return false
		if int(turn.face) < 1 or int(turn.face) > enemy.actions.size():
			return false
		if turn.hand.size() != int(dungeon.hand_size) or not can_supply(turn.hand, available):
			return false
	if entry.has("blight_preview_hand"):
		var preview: Variant = entry.blight_preview_hand
		var preview_deck := available.duplicate()
		preview_deck.append(RunChoices.CORRUPTION)
		if not valid_cards(preview) or preview.size() != int(dungeon.hand_size) \
				or preview.count(RunChoices.CORRUPTION) != 1 \
				or not can_supply(preview, preview_deck):
			return false
	if not entry.has("opening_replacements"):
		return true
	var replacements: Variant = entry.opening_replacements
	if not valid_cards(replacements) or replacements.size() < mini(dungeon.mulligan_limit, dungeon.hand_size):
		return false
	var first_hand: Array = turns[0].hand
	var guards := first_hand.count(GUARD_CARD)
	return guards > 0 and replacements.slice(0, guards).has(GUARD_CARD) \
		and can_supply(first_hand + replacements, available)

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
