extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Validator := preload("res://game/run/maze/MazeValidator.gd")
const Topology := preload("res://game/run/maze/MazeTopology.gd")
const Fallback := preload("res://game/run/maze/MazeFallback.gd")
const RECOVERY_TARGET := 0.55

static func generate(config: Dictionary, run_seed: int, allow_risky: bool) -> Dictionary:
	var master := RandomNumberGenerator.new()
	master.seed = run_seed ^ int(config.generator_version)
	var level_seed := next_seed(master)
	master.seed = level_seed
	var topology_rng := RandomNumberGenerator.new()
	var content_rng := RandomNumberGenerator.new()
	topology_rng.seed = next_seed(master)
	content_rng.seed = next_seed(master)
	var stream_seed := next_seed(master)
	var generator := Topology.new()
	var rejected := {}
	var limit := int(config.max_generation_attempts)
	for attempt in range(1, limit + 1):
		var level := generator.generate(config, topology_rng)
		var error := "topology_search"
		if level != null:
			var checked := Validator.topology(level, config)
			error = checked.error
			if error.is_empty():
				error = populate(level, config, checked.links, content_rng, allow_risky)
			if error.is_empty():
				var result := Validator.validate(level, config, allow_risky)
				if result.error.is_empty():
					return accepted(level, result, level_seed, stream_seed, attempt, rejected, false)
				error = result.error
		rejected[error] = int(rejected.get(error, 0)) + 1
	var fallback := Fallback.build(allow_risky)
	var check := Validator.validate(fallback, config, allow_risky)
	if check.error.is_empty():
		return accepted(fallback, check, level_seed, stream_seed, limit, rejected, true)
	return {"error": "fallback." + check.error, "attempts": limit, "rejected": rejected, "level_seed": level_seed}

static func next_seed(rng: RandomNumberGenerator) -> int:
	return (int(rng.randi()) << 32) | int(rng.randi())

static func populate(level: Level, config: Dictionary, links: Dictionary, rng: RandomNumberGenerator, allow_risky: bool) -> String:
	var recovery := recovery_room(level, links, config.require_recovery_on_all_boss_routes)
	if recovery.is_empty():
		return "no_recovery_room"
	level.rooms[level.entrance_id].kind = Level.ENTRANCE
	level.rooms[level.boss_id].kind = Level.BOSS
	level.rooms[recovery].kind = Level.RECOVERY
	for id in level.sorted_ids():
		var room: Dictionary = level.rooms[id]
		if room.kind == "":
			var roll := rng.randi_range(1, 6 if allow_risky else 5)
			room.roll = roll
			room.kind = Level.type_for_roll(roll)
	return ""

static func recovery_room(level: Level, links: Dictionary, require_all: bool) -> String:
	var from_entrance := Validator.distances(links, level.entrance_id)
	var from_boss := Validator.distances(links, level.boss_id)
	var route_length: int = from_entrance[level.boss_id]
	var target := route_length * RECOVERY_TARGET
	var best := ""
	var best_error := INF
	for id in level.sorted_ids():
		if id == level.entrance_id or id == level.boss_id or from_entrance[id] + from_boss[id] != route_length:
			continue
		var error := absf(from_entrance[id] - target)
		if error >= best_error:
			continue
		if require_all and Validator.distances(links, level.entrance_id, id).has(level.boss_id):
			continue
		best = id
		best_error = error
	return best

static func accepted(level: Level, check: Dictionary, level_seed: int, stream_seed: int,
		attempts: int, rejected: Dictionary, fallback: bool) -> Dictionary:
	return {"error": "", "level": level, "links": check.links, "metrics": check.metrics,
		"level_seed": level_seed, "encounter_seed": stream_seed, "attempts": attempts,
		"rejected": rejected, "fallback": fallback}

static func fingerprint(level: Level, include_content := true) -> String:
	var cells := []
	var edges := level.edges.duplicate()
	edges.sort_custom(func(first: Array, second: Array) -> bool: return str(first) < str(second))
	for id in level.sorted_ids():
		var room: Dictionary = level.rooms[id]
		cells.append([id, room.kind, room.roll] if include_content else id)
	return JSON.stringify([level.entrance_id, level.boss_id, cells, edges])
