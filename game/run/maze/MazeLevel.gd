extends RefCounted

const ENTRANCE := "entrance"
const BOSS := "boss"
const RECOVERY := "recovery"
const ENEMY := "enemy"
const EVENT := "event"
const RISKY_EVENT := "risky_event"

const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

enum Visibility { HIDDEN, DISCOVERED, VISITED }
enum Resolution { UNRESOLVED, RESOLVING, RESOLVED }

var rooms: Dictionary = {}
var edges: Array = []
var entrance_id := ""
var boss_id := ""

static func room_id(cell: Vector2i) -> String:
	return "r_%d_%d" % [cell.x, cell.y]

static func edge(first: String, second: String) -> Array:
	return [first, second] if first < second else [second, first]

static func type_for_roll(roll: int) -> String:
	if roll <= 3:
		return ENEMY
	return EVENT if roll <= 5 else RISKY_EVENT

func add_room(cell: Vector2i, kind := "", roll := 0) -> String:
	var id := room_id(cell)
	rooms[id] = {
		"cell": cell, "kind": kind, "roll": roll,
		"visibility": Visibility.HIDDEN, "resolution": Resolution.UNRESOLVED,
		"visits": 0, "interaction": {},
		"last_visit_resolved": -1, "revisit": {},
	}
	return id

func connect_cells(first: Vector2i, second: Vector2i) -> void:
	edges.append(edge(room_id(first), room_id(second)))

func sorted_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(rooms.keys())
	ids.sort()
	return ids
