extends RefCounted

const MUSCLE_DECAY := "muscle_decay"
const BONE_WEAKNESS := "bone_weakness"
const EXHAUSTION := "exhaustion"
const FLESH_ROT := "flesh_rot"
const INJURY := "injury"
const BROKEN_STANCE := "broken_stance"
const LACERATION := "laceration"
const BREACHED_DEFENSE := "breached_defense"
const DISRUPTION := "disruption"
const HERO := [MUSCLE_DECAY, BONE_WEAKNESS, EXHAUSTION, FLESH_ROT]
const ENEMY := [INJURY, BROKEN_STANCE, LACERATION, BREACHED_DEFENSE]
const PERIODIC := [FLESH_ROT, LACERATION]
const PERIODIC_DAMAGE := 2
const DURATION := {MUSCLE_DECAY: 2, BONE_WEAKNESS: 2, EXHAUSTION: 1, FLESH_ROT: 3,
	INJURY: 2, BROKEN_STANCE: 2, LACERATION: 3, BREACHED_DEFENSE: 2}
const OUTGOING_PERCENT := 80
const INCOMING_PERCENT := 125
const BLOCK_PERCENT := 75

var active := {}
var pending := {}
var events: Array[Dictionary] = []
var observing := false
var tuning: Dictionary

func _init(parameters: Dictionary = {}) -> void:
	tuning = parameters

func duplicate_state():
	var copy = get_script().new(tuning)
	copy.active = active.duplicate(true)
	copy.pending = pending.duplicate(true)
	return copy

func begin_exchange() -> void:
	for id: String in pending:
		var next: Dictionary = pending[id]
		var current: Dictionary = active.get(id, {})
		next.remaining = maxi(int(current.get("remaining", 0)), int(next.remaining))
		next.exchanges = int(current.get("exchanges", 0))
		active[id] = next
	pending.clear()

func apply(id: String, source: String, failure := "") -> bool:
	var deferred := id in HERO or id in PERIODIC
	var destination := pending if deferred else active
	var previous: Dictionary = destination.get(id, {})
	var refreshing := active.has(id) or pending.has(id)
	record(id, "application", source, {"failure": failure, "refresh": refreshing and failure.is_empty()})
	if not failure.is_empty():
		return false
	destination[id] = {"remaining": maxi(int(previous.get("remaining", 0)), parameter(tuning, id, "duration", int(DURATION[id]))),
		"source": source, "exchanges": int(previous.get("exchanges", 0))}
	return true

func finish_exchange(ticked: bool) -> void:
	for id: String in active.keys():
		var entry: Dictionary = active[id]
		entry.exchanges += 1
		record(id, "active", entry.source)
		if id in PERIODIC and not ticked:
			continue
		entry.remaining -= 1
		if entry.remaining == 0 and not pending.has(id):
			record(id, "duration", entry.source, {"value": entry.exchanges})
			active.erase(id)

func clear(reason: String) -> void:
	for id: String in DURATION:
		var current: Dictionary = active.get(id, {})
		var next: Dictionary = pending.get(id, {})
		var remaining := maxi(int(current.get("remaining", 0)), int(next.get("remaining", 0)))
		if remaining > 0 and id in PERIODIC:
			record(id, "missed", str(next.get("source", current.get("source", ""))),
				{"value": remaining, "reason": reason})
		if int(current.get("exchanges", 0)) > 0:
			record(id, "duration", current.source, {"value": current.exchanges})
	active.clear()
	pending.clear()

func count(id: String) -> int:
	return int(active[id].remaining) if active.has(id) else 0

func next_count(id: String) -> int:
	return maxi(count(id), int(pending[id].remaining) if pending.has(id) else 0)

func energy_penalty(next: bool) -> int:
	return int((next_count(EXHAUSTION) if next else count(EXHAUSTION)) > 0)

func source(id: String) -> String:
	return str(active[id].source) if active.has(id) else ""

func tick(id: String, lost: int, lethal: bool, phase_changed: bool, immune: bool) -> void:
	record(id, "tick", source(id), {"hp": lost, "lethal": lethal, "phase": phase_changed, "immune": immune})

func modifier(id: String, field: String, delta: int) -> void:
	if delta != 0:
		record(id, "modifier", source(id), {"field": field, "value": delta})

func record(id: String, kind: String, origin: String, details := {}) -> void:
	if observing:
		events.append({"id": id, "kind": kind, "source": origin}.merged(details))

func drain() -> Array[Dictionary]:
	var completed := events
	events = []
	return completed

func public_state() -> Dictionary:
	var current := {}
	var deferred := {}
	for id: String in active:
		if count(id) > 0:
			current[id] = count(id)
	for id: String in pending:
		deferred[id] = int(pending[id].remaining)
	return {"active": current, "pending": deferred}

static func scale(value: int, first: int, second := 100) -> int:
	@warning_ignore("integer_division")
	return (maxi(value, 0) * first * second + 5000) / 10000


static func parameter(parameters: Dictionary, id: String, field: String, fallback: int) -> int:
	return int(parameters.get(id, {}).get(field, fallback))

func tick_damage(id: String) -> int:
	return parameter(tuning, id, "tick_damage", PERIODIC_DAMAGE)

func block_percent(id: String) -> int:
	return parameter(tuning, id, "block_percent", BLOCK_PERCENT)
