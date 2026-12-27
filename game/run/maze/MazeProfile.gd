extends RefCounted

const LINEAR := "linear"
const MAZE := "maze"
const VERSION := 1
const MAX_GRID_SIZE := 64
const MAX_ROOMS := 256
const MAX_ATTEMPTS := 100
const CORRIDOR_ID := "corridor"

const INTEGER_FIELDS := {
	"generator_version": [VERSION, VERSION],
	"grid_width": [2, MAX_GRID_SIZE],
	"grid_height": [2, MAX_GRID_SIZE],
	"room_count_min": [6, MAX_ROOMS],
	"room_count_max": [6, MAX_ROOMS],
	"shortest_route_rooms_min": [3, MAX_ROOMS],
	"shortest_route_rooms_max": [3, MAX_ROOMS],
	"min_regular_battles_to_boss": [1, MAX_ROOMS],
	"min_junctions": [3, MAX_ROOMS],
	"loop_count_min": [1, 2],
	"loop_count_max": [1, 2],
	"min_optional_dead_ends": [1, MAX_ROOMS],
	"max_dead_end_branch_length": [1, MAX_ROOMS],
	"required_recovery_rooms": [1, 1],
	"max_generation_attempts": [1, MAX_ATTEMPTS],
}

static func layout(rules: Dictionary, override := "") -> String:
	var value: Variant = rules.get("layout_mode", LINEAR) if override.is_empty() else override
	return value if value is String and value in [LINEAR, MAZE] else ""

static func validate(rules: Dictionary, enemies: Dictionary, events: Dictionary) -> String:
	var config: Variant = rules.get("maze")
	if not config is Dictionary:
		return "maze"
	for field: String in INTEGER_FIELDS:
		var value: Variant = config.get(field)
		var bounds: Array = INTEGER_FIELDS[field]
		if not (value is int or value is float) or not is_finite(float(value)) \
				or value < bounds[0] or value > bounds[1] or value != floorf(value):
			return "maze." + field
	for field in ["require_recovery_on_all_boss_routes", "boss_frontier_hint", "reveal_room_roll_animation"]:
		if not config.get(field) is bool:
			return "maze." + field
	if not valid_limits(config):
		return "maze.limits"
	var boss: Variant = enemies.get(rules.get("boss"))
	if not boss is Dictionary or boss.get("boss") != true:
		return "maze.boss"
	var recovery: Variant = config.get("recovery_event_id")
	if not recovery is String or not events.has(recovery) or not rules.events.has(recovery):
		return "maze.recovery_event_id"
	var event: Dictionary = events[recovery]
	var choices: Dictionary = event.choices
	if recovery == CORRIDOR_ID or not choices.has(event.get("safe")) \
			or not choices.values().any(func(choice: Dictionary) -> bool: return choice.effects.get("heal", 0) > 0):
		return "maze.recovery_event_id"
	if not valid_revisit_events(config.get("revisit_events", {}), rules.events, events, recovery):
		return "maze.revisit_events"
	return ""

static func valid_revisit_events(mapping: Variant, primary: Array, events: Dictionary, recovery: String) -> bool:
	if not mapping is Dictionary:
		return false
	for site in mapping:
		var event_id: Variant = mapping[site]
		if site not in primary or site == recovery or not event_id is String \
				or event_id in primary or not events.has(event_id):
			return false
		var choices: Dictionary = events[event_id].choices
		if choices.values().any(func(choice: Dictionary) -> bool:
			return choice.effects.has("reward") or choice.effects.has("encounter")):
			return false
	return true

static func valid_limits(config: Dictionary) -> bool:
	return config.room_count_min <= config.room_count_max \
		and config.room_count_max <= config.grid_width * config.grid_height \
		and config.shortest_route_rooms_min <= config.shortest_route_rooms_max \
		and config.shortest_route_rooms_max < config.room_count_max \
		and config.min_regular_battles_to_boss <= config.shortest_route_rooms_max - 3 \
		and config.loop_count_min <= config.loop_count_max \
		and config.min_optional_dead_ends < config.room_count_max - config.shortest_route_rooms_min \
		and config.min_junctions <= config.room_count_max - config.min_optional_dead_ends - 2
