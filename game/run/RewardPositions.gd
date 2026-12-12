extends RefCounted

static func build(ids: Array, doubled: Array) -> Array[Dictionary]:
	var positions: Array[Dictionary] = []
	for id: String in ids:
		positions.append({"key": id + "#1", "id": id})
		if id in doubled:
			positions.append({"key": id + "#2", "id": id})
	return positions

static func eligible(positions: Array, ids: Array) -> Array:
	return positions.filter(func(position: Dictionary) -> bool: return position.id in ids)

static func draw(positions: Array, count: int, rng: RandomNumberGenerator) -> Array[String]:
	var remaining := positions.duplicate()
	var ids: Array[String] = []
	while ids.size() < count and not remaining.is_empty():
		var chosen: String = remaining[rng.randi_range(0, remaining.size() - 1)].id
		ids.append(chosen)
		remaining = remaining.filter(func(position: Dictionary) -> bool: return position.id != chosen)
	return ids
