extends RefCounted

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Pool := preload("res://game/run/maze/MazeEncounterPool.gd")
const Revisit := preload("res://game/run/maze/MazeRevisit.gd")

var level: Level
var links: Dictionary
var config: Dictionary
var pool: Pool
var boss_enemy := ""
var run_seed: int
var level_seed: int
var generation: Dictionary
var current_id := ""
var previous_id := ""
var steps := 0
var visited_count := 0
var resolved_count := 0
var revisits_enabled := true

func _init(generated: Dictionary, rules: Dictionary, seed_value: int, risky: bool) -> void:
	level = generated.level
	links = generated.links
	config = rules.maze.duplicate(true)
	boss_enemy = rules.boss
	run_seed = seed_value
	level_seed = generated.level_seed
	generation = {
		"attempts": generated.attempts, "fallback": generated.fallback,
		"metrics": generated.metrics, "rejected": generated.rejected,
	}
	pool = Pool.new(rules, generated.encounter_seed, risky)

func begin() -> void:
	current_id = level.entrance_id
	reveal(current_id)
	resolve_current()

func room() -> Dictionary:
	return level.rooms[current_id]

func interaction() -> Dictionary:
	var entry := room()
	return entry.revisit if Revisit.is_active(entry) else entry.interaction

func is_revisiting() -> bool:
	return Revisit.is_active(room())

func can_leave(entry: Dictionary) -> bool:
	return entry.resolution == Level.Resolution.RESOLVED and not Revisit.is_active(entry)

func can_enter(target: String, boss_confirmed: bool) -> bool:
	var needs_confirmation: bool = target == level.boss_id and config.boss_frontier_hint
	return can_leave(room()) and target in links[current_id] \
		and level.rooms[target].visibility != Level.Visibility.HIDDEN and needs_confirmation == boss_confirmed

func enter(target: String) -> void:
	previous_id = current_id
	current_id = target
	steps += 1
	reveal(target)

func reveal(target: String) -> void:
	var entry: Dictionary = level.rooms[target]
	if entry.visibility != Level.Visibility.VISITED:
		visited_count += 1
	entry.visibility = Level.Visibility.VISITED
	entry.visits += 1
	for id: String in links[target]:
		if level.rooms[id].visibility == Level.Visibility.HIDDEN:
			level.rooms[id].visibility = Level.Visibility.DISCOVERED

func resolve_current() -> void:
	var entry := room()
	var record := interaction()
	if entry.resolution != Level.Resolution.RESOLVED:
		resolved_count += 1
		entry.resolution = Level.Resolution.RESOLVED
		if revisits_enabled and Revisit.is_ordinary(entry):
			entry.last_visit_resolved = resolved_count
	if not record.is_empty():
		record.stage = "resolved"
		record.outcome = "resolved"

func prepare_revisit() -> int:
	var entry := room()
	if not revisits_enabled or not Revisit.is_ordinary(entry):
		return 0
	var due := Revisit.is_due(entry, resolved_count)
	entry.last_visit_resolved = resolved_count
	if not due:
		return 0
	entry.revisit = make_revisit(entry)
	return entry.revisit.face

func make_revisit(entry: Dictionary) -> Dictionary:
	return Revisit.generate(level_seed, current_id, entry.interaction.event_id,
		pool.enemies, config.get("revisit_events", {}))

func reveal_face() -> int:
	return room().revisit.face if is_revisiting() else room().roll

func prepare_interaction() -> bool:
	var entry := room()
	entry.resolution = Level.Resolution.RESOLVING
	if not entry.interaction.is_empty():
		return false
	var record := {
		"id": current_id, "stage": "ready", "event_id": "", "enemy_id": "",
		"choice": "", "attempt": 0, "outcome": "", "event_committed": false, "reward_committed": false, "reward_id": "",
	}
	assign_encounter(record, entry.kind)
	entry.interaction = record
	return true

func assign_encounter(record: Dictionary, kind: String) -> void:
	match kind:
		Level.BOSS:
			record.enemy_id = boss_enemy
		Level.ENEMY:
			record.enemy_id = pool.enemy()
		Level.RECOVERY:
			record.event_id = config.recovery_event_id
		Level.EVENT, Level.RISKY_EVENT:
			record.event_id = pool.event(kind == Level.RISKY_EVENT)

func start_attempt(enemy_id: String) -> void:
	var record := interaction()
	record.enemy_id = enemy_id
	record.attempt += 1
	record.stage = "battle"

func can_retreat() -> bool:
	return previous_id in links[current_id] and can_leave(level.rooms[previous_id]) \
		and (room().resolution == Level.Resolution.RESOLVING or is_revisiting()) \
		and interaction().get("stage") == "battle"

func retreat() -> void:
	var record := interaction()
	record.outcome = "fled"
	record.stage = "pending_battle"
	if not is_revisiting():
		room().resolution = Level.Resolution.UNRESOLVED
	enter(previous_id)

func visible_map(can_move: bool) -> Dictionary:
	var nodes := []
	var passages := []
	for id in level.sorted_ids():
		var entry: Dictionary = level.rooms[id]
		if entry.visibility == Level.Visibility.HIDDEN:
			continue
		var visited: bool = entry.visibility == Level.Visibility.VISITED
		var node := {
			"id": id, "cell": entry.cell, "visited": visited,
			"accessible": can_move and id in links[current_id],
			"boss_hint": id == level.boss_id and config.boss_frontier_hint,
		}
		if visited:
			node.kind = entry.kind
			node.resolved = entry.resolution == Level.Resolution.RESOLVED
			if revisits_enabled and Revisit.is_due(entry, resolved_count):
				node.revisit_due = true
			elif entry.revisit.get("stage") == "pending_battle":
				node.revisit_enemy_id = entry.revisit.enemy_id
			var record: Dictionary = entry.interaction
			if record.get("attempt", 0) > 0:
				node.enemy_id = record.enemy_id
			if not record.get("event_id", "").is_empty():
				node.content_group = "event"
				node.content_id = record.event_id
			elif not record.get("enemy_id", "").is_empty():
				node.content_group = "enemy"
				node.content_id = record.enemy_id
		nodes.append(node)
	for edge: Array in level.edges:
		if level.rooms[edge[0]].visibility == Level.Visibility.VISITED or level.rooms[edge[1]].visibility == Level.Visibility.VISITED:
			passages.append(edge.duplicate())
	return {"current_id": current_id, "nodes": nodes, "edges": passages}
