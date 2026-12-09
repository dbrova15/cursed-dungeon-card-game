extends RefCounted

static func add(counts: Dictionary, key: String, amount: int = 1) -> void:
	counts[key] = int(counts.get(key, 0)) + amount

static func bucket(table: Dictionary, id: String) -> Dictionary:
	if not table.has(id):
		table[id] = {}
	return table[id]

static func sum_into(target: Dictionary, values: Dictionary) -> void:
	for key: String in values:
		add(target, key, int(values[key]))
