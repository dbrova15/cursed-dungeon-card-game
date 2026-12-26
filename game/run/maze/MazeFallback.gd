extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")

const ROUTES := [
	[Vector2i(0, 6), Vector2i(1, 6), Vector2i(1, 5), Vector2i(2, 5), Vector2i(2, 4),
		Vector2i(3, 4), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(5, 2), Vector2i(5, 1)],
	[Vector2i(1, 5), Vector2i(1, 4), Vector2i(2, 4)],
	[Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(6, 4)],
	[Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)],
	[Vector2i(4, 2), Vector2i(4, 1)],
]
const BATTLES := [Vector2i(1, 6), Vector2i(1, 5), Vector2i(2, 4), Vector2i(3, 3),
	Vector2i(4, 3), Vector2i(5, 2), Vector2i(5, 3), Vector2i(4, 5)]

static func build(allow_risky: bool) -> Level:
	var result := Level.new()
	for route: Array in ROUTES:
		for cell: Vector2i in route:
			var roll := 2 if cell in BATTLES else (6 if allow_risky and cell in [Vector2i(2, 5), Vector2i(6, 4)] else 4)
			result.add_room(cell, Level.type_for_roll(roll), roll)
		for index in range(1, route.size()):
			result.connect_cells(route[index - 1], route[index])
	result.entrance_id = result.add_room(Vector2i(0, 6), Level.ENTRANCE)
	result.boss_id = result.add_room(Vector2i(5, 1), Level.BOSS)
	result.add_room(Vector2i(3, 4), Level.RECOVERY)
	return result
