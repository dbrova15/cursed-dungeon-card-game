extends RefCounted

const RITUAL := "flesh_rot"
var bonus := {}
var since := 0
var events: Array[Dictionary] = []
var observing := false

func duplicate_state():
	var copy = get_script().new()
	copy.bonus = bonus.duplicate()
	copy.since = since
	return copy

func create(spec: Dictionary, exchange: int) -> void:
	if bonus.is_empty():
		record("created")
	else:
		record("refreshed")
	bonus = spec
	since = exchange

func consume(exchange: int, damage_delta: int, hp_delta: int, applied: bool) -> void:
	record("used", exchange - since, damage_delta, hp_delta, applied)
	bonus = {}

func disrupt(exchange: int) -> bool:
	var available := not bonus.is_empty()
	record("disrupted" if available else "no_target", exchange - since if available else 0)
	bonus = {}
	return available

func clear(exchange: int) -> void:
	if not bonus.is_empty():
		record("unused", exchange - since)
		bonus = {}

func record(kind: String, waited := 0, damage := 0, hp := 0, applied := false) -> void:
	if observing:
		events.append({"kind": kind, "waited": waited, "damage": damage, "hp": hp, "applied": applied})

func drain() -> Array[Dictionary]:
	var completed := events
	events = []
	return completed
