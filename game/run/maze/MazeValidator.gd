extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")

static func validate(level: RefCounted, config: Dictionary, allow_risky: bool) -> Dictionary:
	var result := topology(level, config)
	if not result.error.is_empty():
		return result
	var recovery: Array[String] = []
	for id: String in level.sorted_ids():
		var room: Dictionary = level.rooms[id]
		var roll: Variant = room.get("roll")
		var kind: Variant = room.get("kind")
		if not roll is int or not kind is String:
			return invalid("room_content")
		if id == level.entrance_id or id == level.boss_id:
			var expected := Level.ENTRANCE if id == level.entrance_id else Level.BOSS
			if kind != expected or roll != 0:
				return invalid("endpoint_content")
		elif kind == Level.RECOVERY and roll == 0:
			recovery.append(id)
		elif roll < 1 or roll > 6 or kind != Level.type_for_roll(roll) \
				or (not allow_risky and kind == Level.RISKY_EVENT):
			return invalid("room_roll")
	if recovery.size() != int(config.required_recovery_rooms):
		return invalid("recovery_count")
	var from_entrance := distances(result.links, level.entrance_id)
	var from_boss := distances(result.links, level.boss_id)
	var recovery_id := recovery[0]
	if from_entrance[recovery_id] + from_boss[recovery_id] != from_entrance[level.boss_id]:
		return invalid("recovery_route")
	if config.require_recovery_on_all_boss_routes \
			and distances(result.links, level.entrance_id, recovery_id).has(level.boss_id):
		return invalid("recovery_bypass")
	var minimum := minimum_battles(level, result.links)
	if minimum < int(config.min_regular_battles_to_boss):
		return invalid("min_regular_battles")
	result.metrics.min_regular_battles = minimum
	return result

static func topology(level: RefCounted, config: Dictionary) -> Dictionary:
	var count: int = level.rooms.size()
	if count < config.room_count_min or count > config.room_count_max:
		return invalid("room_count")
	if not level.rooms.has(level.entrance_id) or not level.rooms.has(level.boss_id) or level.entrance_id == level.boss_id:
		return invalid("endpoints")
	var graph := adjacency(level, Vector2i(int(config.grid_width), int(config.grid_height)))
	if not graph.error.is_empty():
		return graph
	var links: Dictionary = graph.links
	var entrance: Vector2i = level.rooms[level.entrance_id].cell
	if links[level.entrance_id].size() != 1 or links[level.boss_id].size() != 1 \
			or (entrance.x not in [0, int(config.grid_width) - 1] and entrance.y not in [0, int(config.grid_height) - 1]):
		return invalid("endpoint_degree_or_position")
	return validate_paths(level, links, config)

static func adjacency(level: RefCounted, size: Vector2i) -> Dictionary:
	var links := {}
	for id in level.rooms:
		var room: Variant = level.rooms[id]
		if not id is String or not room is Dictionary or not room.get("cell") is Vector2i:
			return invalid("room")
		var cell: Vector2i = room.cell
		if id != Level.room_id(cell) or not Rect2i(Vector2i.ZERO, size).has_point(cell):
			return invalid("coordinates")
		links[id] = []
	for pair in level.edges:
		if not pair is Array or pair.size() != 2 or not pair[0] is String or not pair[1] is String:
			return invalid("edge")
		var first: String = pair[0]
		var second: String = pair[1]
		if first >= second or not links.has(first) or not links.has(second) or second in links[first]:
			return invalid("edge")
		var delta: Vector2i = (level.rooms[first].cell - level.rooms[second].cell).abs()
		if delta.x + delta.y != 1:
			return invalid("edge_distance")
		links[first].append(second)
		links[second].append(first)
	for adjacent: Array in links.values():
		adjacent.sort()
	return {"error": "", "links": links}

static func validate_paths(level: RefCounted, links: Dictionary, config: Dictionary) -> Dictionary:
	var from_entrance := distances(links, level.entrance_id)
	if from_entrance.size() != links.size():
		return invalid("disconnected")
	var length: int = from_entrance[level.boss_id] + 1
	if length < config.shortest_route_rooms_min or length > config.shortest_route_rooms_max:
		return invalid("shortest_route")
	var loops: int = level.edges.size() - links.size() + 1
	if loops < config.loop_count_min or loops > config.loop_count_max:
		return invalid("loops")
	if not alternate_path(links, from_entrance, level.entrance_id, level.boss_id):
		return invalid("no_alternate_route")
	var junctions := 0
	var dead_ends := 0
	for id: String in links:
		if links[id].size() >= 3:
			junctions += 1
		if links[id].size() == 1 and id not in [level.entrance_id, level.boss_id]:
			dead_ends += 1
			if dead_end_length(links, id) > config.max_dead_end_branch_length:
				return invalid("dead_end_length")
	if junctions < config.min_junctions or dead_ends < config.min_optional_dead_ends:
		return invalid("junctions_or_dead_ends")
	return {"error": "", "links": links, "metrics": {
		"rooms": links.size(), "shortest_route_rooms": length, "loops": loops,
		"junctions": junctions, "dead_ends": dead_ends,
	}}

static func distances(links: Dictionary, start: String, blocked := "", removed_edge: Array = []) -> Dictionary:
	var queue: Array[String] = [start]
	var seen := {start: 0}
	var index := 0
	while index < queue.size():
		var room := queue[index]
		index += 1
		for next: String in links[room]:
			if next == blocked or seen.has(next):
				continue
			if not removed_edge.is_empty() and room in removed_edge and next in removed_edge:
				continue
			seen[next] = seen[room] + 1
			queue.append(next)
	return seen

static func alternate_path(links: Dictionary, from_start: Dictionary, start: String, boss: String) -> bool:
	var current := boss
	while current != start:
		for previous: String in links[current]:
			if from_start[previous] != from_start[current] - 1:
				continue
			if current != boss and previous != start and distances(links, start, "", [previous, current]).has(boss):
				return true
			current = previous
			break
	return false

static func dead_end_length(links: Dictionary, leaf: String) -> int:
	var current := leaf
	var previous := ""
	var length := 0
	while links[current].size() < 3:
		var onward := ""
		for next: String in links[current]:
			if next != previous:
				onward = next
				break
		if onward.is_empty():
			break
		previous = current
		current = onward
		length += 1
	return length

static func minimum_battles(level: RefCounted, links: Dictionary) -> int:
	var costs := {level.entrance_id: 0}
	var queue: Array[String] = [level.entrance_id]
	while not queue.is_empty():
		var room: String = queue.pop_front()
		for next: String in links[room]:
			var cost := 1 if level.rooms[next].kind == Level.ENEMY else 0
			var distance: int = costs[room] + cost
			if distance >= costs.get(next, links.size()):
				continue
			costs[next] = distance
			if cost == 0:
				queue.push_front(next)
			else:
				queue.append(next)
	return costs[level.boss_id]

static func invalid(reason: String) -> Dictionary:
	return {"error": reason}
