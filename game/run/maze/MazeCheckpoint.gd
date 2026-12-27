extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Profile := preload("res://game/run/maze/MazeProfile.gd")
const Validator := preload("res://game/run/maze/MazeValidator.gd")
const Progress := preload("res://game/run/maze/MazeProgress.gd")
const Revisit := preload("res://game/run/maze/MazeRevisit.gd")

const ORIGINAL_VERSION := 1
const VERSION := 2
const MAX_WHOLE := 9007199254740991

static func encode(maze: Progress, rng: RandomNumberGenerator, level_id: String, difficulty: String) -> Dictionary:
	var room_rows: Array[Dictionary] = []
	for id in maze.level.sorted_ids():
		var room: Dictionary = maze.level.rooms[id]
		var cell: Vector2i = room.cell
		var row := {"id": id, "cell": [cell.x, cell.y], "kind": room.kind,
			"roll": null if room.roll == 0 else room.roll, "visibility": room.visibility,
			"resolution": room.resolution, "visits": room.visits, "interaction": room.interaction.duplicate(true)}
		if maze.revisits_enabled:
			row.last_visit_resolved = room.last_visit_resolved
			row.revisit = room.revisit.duplicate(true)
		room_rows.append(row)
	return {
		"schema_version": VERSION if maze.revisits_enabled else ORIGINAL_VERSION,
		"generator_version": maze.config.generator_version,
		"level_id": level_id, "difficulty": difficulty, "config": maze.config.duplicate(true),
		"run_seed": str(maze.run_seed), "level_seed": str(maze.level_seed),
		"entrance_id": maze.level.entrance_id, "boss_id": maze.level.boss_id,
		"current_id": maze.current_id, "previous_id": maze.previous_id,
		"steps": maze.steps, "visited": maze.visited_count, "resolved": maze.resolved_count,
		"rooms": room_rows, "edges": maze.level.edges.duplicate(true),
		"run_rng": rng_values(rng), "pool_rng": rng_values(maze.pool.rng),
		"boss_enemy": maze.boss_enemy, "reserve_enemy": maze.pool.reserve_enemy,
		"enemy_pool": Array(maze.pool.enemies), "event_pool": Array(maze.pool.events),
		"enemy_deck": Array(maze.pool.enemy_deck),
		"event_deck": Array(maze.pool.event_deck), "corridor_used": maze.pool.corridor_used,
		"generation": maze.generation.duplicate(true),
	}

static func decode(raw: Variant, rules: Dictionary, enemies: Dictionary, events: Dictionary, difficulty: String) -> Dictionary:
	if not raw is Dictionary or not whole(raw.get("schema_version"), ORIGINAL_VERSION, VERSION):
		return {"error": "schema_version"}
	var revisits_enabled: bool = raw.schema_version == VERSION
	if not raw.get("level_id") is String or not raw.get("difficulty") is String \
			or raw.level_id != rules.dungeon_id or raw.difficulty != difficulty:
		return {"error": "level_or_difficulty"}
	var saved_config: Variant = raw.get("config")
	if not saved_config is Dictionary or not whole(raw.get("generator_version"), 1) \
			or not whole(saved_config.get("generator_version"), int(raw.generator_version), int(raw.generator_version)):
		return {"error": "generator_version"}
	var saved_rules := rules.duplicate()
	if not raw.get("boss_enemy") is String or not raw.get("reserve_enemy") is String 			or not valid_deck(raw.get("enemy_pool"), rules.enemies) or raw.enemy_pool.is_empty() 			or not valid_deck(raw.get("event_pool"), rules.events) or raw.event_pool.is_empty() 			or raw.reserve_enemy not in rules.enemies or raw.reserve_enemy in raw.enemy_pool 			or Profile.CORRIDOR_ID in raw.event_pool:
		return {"error": "content_pool"}
	saved_rules.boss = raw.boss_enemy
	saved_rules.maze = saved_config.duplicate(true)
	if saved_rules.maze.get("recovery_event_id") in raw.event_pool:
		return {"error": "content_pool"}
	saved_rules.maze.generator_version = Profile.VERSION
	if not Profile.validate(saved_rules, enemies, events).is_empty():
		return {"error": "config"}
	saved_rules.maze.generator_version = raw.generator_version
	if not decimal(raw.get("run_seed")) or not decimal(raw.get("level_seed")) \
			or not rng_valid(raw.get("run_rng")) or not rng_valid(raw.get("pool_rng")):
		return {"error": "rng"}
	var graph := read_graph(raw, saved_rules.maze, revisits_enabled)
	if graph == null:
		return {"error": "rooms_or_edges"}
	var risky := difficulty != "easy"
	var validation := Validator.validate(graph, saved_rules.maze, risky)
	if not validation.error.is_empty():
		return {"error": validation.error}
	if not valid_progress(raw, graph, validation.links, saved_rules, events, risky):
		return {"error": "progress"}
	var generation: Variant = raw.get("generation")
	if not generation is Dictionary or not whole(generation.get("attempts"), 1, int(saved_config.max_generation_attempts)) \
			or not generation.get("fallback") is bool or not generation.get("rejected") is Dictionary:
		return {"error": "generation"}
	var rejected := {}
	for reason in generation.rejected:
		if not reason is String or not whole(generation.rejected[reason], 1, int(generation.attempts)):
			return {"error": "generation"}
		rejected[reason] = int(generation.rejected[reason])
	var restored := Progress.new({
		"level": graph, "links": validation.links, "metrics": validation.metrics,
		"level_seed": raw.level_seed.to_int(), "encounter_seed": raw.pool_rng.seed.to_int(),
		"attempts": int(generation.attempts), "fallback": generation.fallback, "rejected": rejected,
	}, saved_rules, raw.run_seed.to_int(), risky)
	if not restore_pool(raw, restored):
		return {"error": "pool"}
	restored.current_id = raw.current_id
	restored.previous_id = raw.previous_id
	restored.steps = int(raw.steps)
	restored.visited_count = int(raw.visited)
	restored.resolved_count = int(raw.resolved)
	restored.revisits_enabled = revisits_enabled
	return {"error": "", "progress": restored,
		"rng_seed": raw.run_rng.seed.to_int(), "rng_state": raw.run_rng.state.to_int()}

static func read_graph(raw: Dictionary, config: Dictionary, revisits_enabled: bool) -> Level:
	if not raw.get("rooms") is Array or not raw.get("edges") is Array or not raw.get("entrance_id") is String \
			or not raw.get("boss_id") is String or raw.rooms.size() > config.room_count_max \
			or raw.edges.size() > config.room_count_max + config.loop_count_max:
		return null
	var graph := Level.new()
	for entry in raw.rooms:
		if not entry is Dictionary or not entry.get("cell") is Array or entry.cell.size() != 2:
			return null
		var cell: Array = entry.cell
		if not whole(cell[0], 0, int(config.grid_width) - 1) or not whole(cell[1], 0, int(config.grid_height) - 1) \
				or not entry.get("kind") is String or not entry.has("roll") \
				or (entry.roll != null and not whole(entry.roll, 1, 6)):
			return null
		if not whole(entry.get("visibility"), 0, Level.Visibility.VISITED) \
				or not whole(entry.get("resolution"), Level.Resolution.UNRESOLVED, Level.Resolution.RESOLVED) \
				or int(entry.resolution) == Level.Resolution.RESOLVING \
				or not whole(entry.get("visits"), 0) or not entry.get("interaction") is Dictionary:
			return null
		var position := Vector2i(int(cell[0]), int(cell[1]))
		var id := Level.room_id(position)
		if graph.rooms.has(id) or not entry.get("id") is String or entry.id != id:
			return null
		graph.add_room(position, entry.kind, 0 if entry.roll == null else int(entry.roll))
		var room: Dictionary = graph.rooms[id]
		room.visibility = int(entry.visibility)
		room.resolution = int(entry.resolution)
		room.visits = int(entry.visits)
		room.interaction = entry.interaction.duplicate(true)
		if room.interaction.has("attempt") and whole(room.interaction.attempt, 0):
			room.interaction.attempt = int(room.interaction.attempt)
		if revisits_enabled and not read_revisit(entry, room):
			return null
	graph.edges = raw.edges.duplicate(true)
	graph.entrance_id = raw.entrance_id
	graph.boss_id = raw.boss_id
	return graph

static func read_revisit(entry: Dictionary, room: Dictionary) -> bool:
	if not whole(entry.get("last_visit_resolved"), -1) or not entry.get("revisit") is Dictionary:
		return false
	room.last_visit_resolved = int(entry.last_visit_resolved)
	if entry.revisit.is_empty():
		return true
	if not whole(entry.revisit.get("face"), 1, 6) or not whole(entry.revisit.get("attempt"), 0, room.visits - 1):
		return false
	room.revisit = entry.revisit.duplicate(true)
	room.revisit.face = int(room.revisit.face)
	room.revisit.attempt = int(room.revisit.attempt)
	return true

static func valid_progress(raw: Dictionary, graph: Level, links: Dictionary, rules: Dictionary, events: Dictionary, risky: bool) -> bool:
	if not raw.get("current_id") is String or not raw.get("previous_id") is String or not whole(raw.get("steps"), 0) \
			or not whole(raw.get("visited"), 1, graph.rooms.size()) or not whole(raw.get("resolved"), 1, graph.rooms.size()):
		return false
	var current: Dictionary = graph.rooms.get(raw.current_id, {})
	if current.is_empty() or current.resolution != Level.Resolution.RESOLVED or Revisit.is_active(current):
		return false
	if raw.steps == 0:
		if raw.current_id != graph.entrance_id or not raw.previous_id.is_empty():
			return false
	elif raw.previous_id not in links[raw.current_id] or graph.rooms[raw.previous_id].visibility != Level.Visibility.VISITED:
		return false
	var visited := 0
	var visits := 0
	var resolved := 0
	var corridors := 0
	for id: String in graph.rooms:
		var room: Dictionary = graph.rooms[id]
		visits += room.visits
		var seen: bool = room.visits > 0
		if seen != (room.visibility == Level.Visibility.VISITED):
			return false
		if seen:
			visited += 1
			for neighbor: String in links[id]:
				if graph.rooms[neighbor].visibility == Level.Visibility.HIDDEN:
					return false
		if room.visibility == Level.Visibility.DISCOVERED and not links[id].any(
				func(neighbor: String) -> bool: return graph.rooms[neighbor].visibility == Level.Visibility.VISITED):
			return false
		var done: bool = room.resolution == Level.Resolution.RESOLVED
		resolved += int(done)
		corridors += int(room.interaction.get("event_id") == Profile.CORRIDOR_ID)
		if not valid_interaction(id, room, rules, raw, events, risky):
			return false
		if raw.schema_version == VERSION and not valid_revisit(id, room, rules.maze, raw, events):
			return false
	return visits == raw.steps + 1 and visited == raw.visited and resolved == raw.resolved \
		and corridors <= 1 and raw.get("corridor_used") == (corridors == 1)

static func valid_revisit(id: String, room: Dictionary, config: Dictionary, raw: Dictionary, events: Dictionary) -> bool:
	var record: Dictionary = room.revisit
	if not Revisit.is_ordinary(room) or room.resolution != Level.Resolution.RESOLVED:
		return room.last_visit_resolved == -1 and record.is_empty()
	if not whole(room.last_visit_resolved, 2, int(raw.resolved)):
		return false
	if record.is_empty():
		return true
	var expected := Revisit.generate(raw.level_seed.to_int(), id, room.interaction.event_id,
		raw.enemy_pool, config.get("revisit_events", {}))
	if record.face != expected.face or record.get("enemy_id") != expected.enemy_id \
			or record.get("event_id") != expected.event_id or not record.get("event_committed") is bool \
			or not record.get("choice") is String:
		return false
	if record.get("stage") == "pending_battle":
		if expected.enemy_id.is_empty() or record.get("outcome") != "fled":
			return false
	elif record.get("stage") != "resolved" or record.get("outcome") != "resolved":
		return false
	if not expected.event_id.is_empty():
		return record.attempt == 0 and record.event_committed and events[expected.event_id].choices.has(record.choice)
	return (record.attempt > 0) == not expected.enemy_id.is_empty() \
		and not record.event_committed and record.choice.is_empty()

static func valid_interaction(id: String, room: Dictionary, rules: Dictionary, raw: Dictionary, events: Dictionary, risky: bool) -> bool:
	var record: Dictionary = room.interaction
	var resolved: bool = room.resolution == Level.Resolution.RESOLVED
	if room.kind == Level.ENTRANCE:
		return resolved and room.visits > 0 and record.is_empty()
	if room.visits == 0:
		return not resolved and record.is_empty()
	if room.kind == Level.BOSS or not record.get("id") is String or record.id != id \
			or not record.get("stage") is String or not record.get("outcome") is String \
			or not whole(record.get("attempt"), 0, int(raw.steps)) \
			or not record.get("event_committed") is bool or not record.get("reward_committed") is bool 			or not record.get("reward_id") is String 			or record.reward_committed != (record.reward_id in rules.rewards) 			or (not record.reward_committed and not record.reward_id.is_empty()):
		return false
	if resolved:
		if record.get("stage") != "resolved" or record.get("outcome") != "resolved":
			return false
	elif record.get("stage") != "pending_battle" or record.get("outcome") != "fled" or record.reward_committed:
		return false
	var event: Variant = record.get("event_id")
	var enemy: Variant = record.get("enemy_id")
	if not event is String or not enemy is String or not record.get("choice") is String:
		return false
	if room.kind == Level.ENEMY:
		return event.is_empty() and enemy in raw.enemy_pool \
			and record.attempt > 0 and not record.event_committed and record.choice.is_empty()
	if not events.has(event) or not events[event].choices.has(record.choice) or not record.event_committed:
		return false
	if event not in raw.event_pool and event not in [rules.maze.recovery_event_id, Profile.CORRIDOR_ID]:
		return false
	if (room.kind == Level.RECOVERY) != (event == rules.maze.recovery_event_id):
		return false
	if event == Profile.CORRIDOR_ID:
		return (room.kind == Level.RISKY_EVENT) == risky and (
			(enemy == raw.get("reserve_enemy") and record.attempt > 0) or (resolved and enemy.is_empty() and record.attempt == 0))
	return resolved and enemy.is_empty() and record.attempt == 0

static func restore_pool(raw: Dictionary, maze: Progress) -> bool:
	var pool := maze.pool
	if not valid_deck(raw.get("enemy_deck"), raw.enemy_pool) or not valid_deck(raw.get("event_deck"), raw.event_pool):
		return false
	pool.reserve_enemy = raw.reserve_enemy
	pool.enemies.assign(raw.enemy_pool)
	pool.events.assign(raw.event_pool)
	pool.enemy_deck.assign(raw.enemy_deck)
	pool.event_deck.assign(raw.event_deck)
	pool.corridor_used = raw.corridor_used
	pool.rng.state = raw.pool_rng.state.to_int()
	return true

static func valid_deck(deck: Variant, pool: Array) -> bool:
	if not deck is Array or deck.size() > pool.size():
		return false
	var seen := {}
	for id in deck:
		if not id is String or id not in pool or seen.has(id):
			return false
		seen[id] = true
	return true

static func rng_values(rng: RandomNumberGenerator) -> Dictionary:
	return {"seed": str(rng.seed), "state": str(rng.state)}

static func rng_valid(rng: Variant) -> bool:
	return rng is Dictionary and decimal(rng.get("seed")) and decimal(rng.get("state"))

static func decimal(value: Variant) -> bool:
	return value is String and value.is_valid_int() and str(value.to_int()) == value

static func whole(value: Variant, minimum: int, maximum := MAX_WHOLE) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == floorf(value)
