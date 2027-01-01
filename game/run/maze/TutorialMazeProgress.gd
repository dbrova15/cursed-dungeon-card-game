extends "res://game/run/maze/MazeProgress.gd"

var _rooms: Dictionary
var _revisit: Dictionary
var _goals: Array[String] = []
var _regular_event_room := ""
var _risky_event_room := ""

func _init(scenario: Dictionary, rules: Dictionary, seed_value: int, risky: bool) -> void:
	super(scenario, rules, seed_value, risky)
	_rooms = scenario.rooms
	_revisit = scenario.revisit
	_goals.assign(_rooms.keys())
	_goals.erase(_revisit.room)

	for id: String in _rooms:
		match level.rooms[id].kind:
			Level.EVENT:
				_regular_event_room = id
			Level.RISKY_EVENT:
				_risky_event_room = id

func enter(target: String) -> void:
	if target == _risky_event_room and level.rooms[_regular_event_room].visibility != Level.Visibility.VISITED:
		swap_unvisited_events()
	super(target)

func swap_unvisited_events() -> void:
	# Спочатку пояснюємо звичайну подію, незалежно від обраного проходу.
	var regular: Dictionary = level.rooms[_regular_event_room]
	var risky: Dictionary = level.rooms[_risky_event_room]
	for property in ["kind", "roll"]:
		var previous: Variant = regular[property]
		regular[property] = risky[property]
		risky[property] = previous
	var regular_encounter: String = _rooms[_regular_event_room].encounter
	_rooms[_regular_event_room].encounter = _rooms[_risky_event_room].encounter
	_rooms[_risky_event_room].encounter = regular_encounter
	var previous_room := _regular_event_room
	_regular_event_room = _risky_event_room
	_risky_event_room = previous_room

func assign_encounter(record: Dictionary, kind: String) -> void:
	var encounter: String = _rooms[current_id].encounter
	if kind == Level.ENEMY:
		record.enemy_id = encounter
	else:
		record.event_id = encounter

func make_revisit(_entry: Dictionary) -> Dictionary:
	return Revisit.create_record(_revisit.face, "")

func explored() -> int:
	var count := 0
	for id in _goals:
		if level.rooms[id].resolution == Level.Resolution.RESOLVED:
			count += 1
	return count

func reached_exit() -> bool:
	return current_id == level.entrance_id and explored() == _goals.size()

func visible_map(can_move: bool) -> Dictionary:
	var projection := super.visible_map(can_move)
	var done := explored()
	projection.lesson_hint = _hint(done)
	projection.lesson_progress = {"done": done, "total": _goals.size(), "left": _goals.size() - done}
	if can_move:
		projection.lesson_focus = _next_direction(done == _goals.size())
	return projection

func _hint(done: int) -> String:
	if current_id == level.entrance_id:
		return "tutorial.maze_enter" if steps == 0 else "tutorial.maze_incomplete"
	if Revisit.is_due(level.rooms[_revisit.room], resolved_count):
		return _revisit.hint
	if done == _goals.size():
		return "tutorial.maze_exit" if current_id == _revisit.room else "tutorial.maze_return"
	if room().visits > 1:
		return "tutorial.maze_early"
	return _rooms[current_id].hint

# Фокус веде відомими проходами до найближчої цілі. Усі сусіди лишаються доступними.
func _next_direction(returning: bool) -> String:
	var queue: Array[String] = [current_id]
	var first_step := {current_id: ""}
	while not queue.is_empty():
		var id: String = queue.pop_front()
		for neighbor: String in links[id]:
			if first_step.has(neighbor) or level.rooms[neighbor].visibility == Level.Visibility.HIDDEN:
				continue
			first_step[neighbor] = neighbor if id == current_id else first_step[id]
			if returning and neighbor == level.entrance_id:
				return first_step[neighbor]
			if not returning and level.rooms[neighbor].visibility == Level.Visibility.DISCOVERED:
				return first_step[neighbor]
			queue.append(neighbor)
	return ""
