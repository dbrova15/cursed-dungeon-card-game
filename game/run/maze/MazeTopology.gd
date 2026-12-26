extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const SEARCH_BUDGET_PER_ROOM := 64

var _bounds: Rect2i
var _rng: RandomNumberGenerator
var _budget: int
var _path: Array[Vector2i] = []
var _used: Dictionary = {}

func generate(config: Dictionary, rng: RandomNumberGenerator) -> Level:
	_bounds = Rect2i(0, 0, int(config.grid_width), int(config.grid_height))
	_rng = rng
	_path.clear()
	_used.clear()
	var count := _rng.randi_range(int(config.room_count_min), int(config.room_count_max))
	var length := _rng.randi_range(int(config.shortest_route_rooms_min), int(config.shortest_route_rooms_max))
	_budget = length * SEARCH_BUDGET_PER_ROOM
	var start := pick_entrance()
	_path.append(start)
	_used[start] = true
	if not extend_path(length):
		return null
	var level := Level.new()
	for cell in _path:
		level.add_room(cell)
	for index in range(1, length):
		level.connect_cells(_path[index - 1], _path[index])
	level.entrance_id = Level.room_id(start)
	level.boss_id = Level.room_id(_path.back())
	var origins := _path.slice(1, length - 1)
	var loops := _rng.randi_range(int(config.loop_count_min), int(config.loop_count_max))
	loops = mini(loops, count - length - int(config.min_optional_dead_ends))
	if loops < int(config.loop_count_min) or not add_detours(level, loops, origins):
		return null
	if not add_branches(level, origins, count, int(config.max_dead_end_branch_length), int(config.min_optional_dead_ends)):
		return null
	return level

func pick_entrance() -> Vector2i:
	var cells: Array[Vector2i] = []
	for x in _bounds.size.x:
		for y in _bounds.size.y:
			if x in [0, _bounds.size.x - 1] or y in [0, _bounds.size.y - 1]:
				cells.append(Vector2i(x, y))
	return cells[_rng.randi_range(0, cells.size() - 1)]

func extend_path(length: int) -> bool:
	if _path.size() == length:
		return true
	_budget -= 1
	if _budget < 0:
		return false
	var cells := open_neighbors(_path.back())
	while not cells.is_empty() and _budget >= 0:
		var next: Vector2i = cells.pop_at(_rng.randi_range(0, cells.size() - 1))
		_used[next] = true
		_path.append(next)
		if extend_path(length):
			return true
		_path.pop_back()
		_used.erase(next)
	return false

func add_detours(level: Level, count: int, origins: Array[Vector2i]) -> bool:
	for unused in count:
		var options: Array[Array] = []
		for middle in range(2, _path.size() - 2):
			var first := _path[middle - 1]
			var last := _path[middle + 1]
			var delta := (first - last).abs()
			var fourth := first + last - _path[middle]
			if delta == Vector2i.ONE and is_open(fourth):
				options.append([first, fourth, last])
		if options.is_empty():
			return false
		var path := options[_rng.randi_range(0, options.size() - 1)]
		add_cell(level, path[0], path[1])
		level.connect_cells(path[1], path[2])
		origins.append(path[1])
	return true

func add_branches(level: Level, origins: Array[Vector2i], count: int, max_length: int, min_leaves: int) -> bool:
	var leaves := 0
	while level.rooms.size() < count:
		var available: Array[Vector2i] = []
		for cell in origins:
			if not open_neighbors(cell).is_empty():
				available.append(cell)
		if available.is_empty():
			return false
		var current := available[_rng.randi_range(0, available.size() - 1)]
		var reserve := maxi(0, min_leaves - leaves - 1)
		var length := _rng.randi_range(1, mini(count - level.rooms.size() - reserve, max_length))
		for step in length:
			var neighbors := open_neighbors(current)
			if neighbors.is_empty():
				break
			var next := neighbors[_rng.randi_range(0, neighbors.size() - 1)]
			add_cell(level, current, next)
			current = next
		leaves += 1
	return true

func add_cell(level: Level, from: Vector2i, cell: Vector2i) -> void:
	_used[cell] = true
	level.add_room(cell)
	level.connect_cells(from, cell)

func open_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	for direction: Vector2i in Level.DIRECTIONS:
		if is_open(cell + direction):
			neighbors.append(cell + direction)
	return neighbors

func is_open(cell: Vector2i) -> bool:
	return _bounds.has_point(cell) and not _used.has(cell)
