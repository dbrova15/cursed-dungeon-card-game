extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const ROOMS_BEFORE_CHECK := 3

static func is_ordinary(room: Dictionary) -> bool:
	return room.kind in [Level.ENEMY, Level.EVENT, Level.RISKY_EVENT]

static func is_due(room: Dictionary, resolved_count: int) -> bool:
	return room.last_visit_resolved >= 0 and room.revisit.is_empty() \
		and resolved_count - room.last_visit_resolved >= ROOMS_BEFORE_CHECK

static func is_active(room: Dictionary) -> bool:
	return not room.revisit.is_empty() and room.revisit.stage != "resolved"

static func generate(level_seed: int, room_id: String, event_id: String, enemies: Array, events: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = level_seed ^ hash("maze-revisit:" + room_id)
	var face := rng.randi_range(1, 6)
	var enemy := ""
	var event := ""
	match face:
		4, 5:
			enemy = enemies[rng.randi_range(0, enemies.size() - 1)]
		6:
			event = events.get(event_id, "")
	return create_record(face, enemy, event)

static func create_record(face: int, enemy: String, event := "") -> Dictionary:
	return {
		"face": face, "enemy_id": enemy, "event_id": event, "stage": "ready", "outcome": "",
		"attempt": 0, "choice": "", "event_committed": false,
	}
