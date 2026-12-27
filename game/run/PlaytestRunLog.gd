extends RefCounted

const DIRECTORY := "user://playtests/runs"
const SCHEMA_VERSION := 1
const Phase := DungeonRun.Phase

var _path := ""
var _file: FileAccess
var _started_at := 0
var _paused_at := -1
var _paused_ms := 0
var _boss: Dictionary = {}
var _counts := {
	"battles_started": 0, "battles_won": 0, "escapes": 0,
	"events_entered": 0, "event_choices": 0, "recovery_visits": 0, "recovery_choices": 0,
	"healing_received": 0, "rewards_claimed": 0,
}

func start(run: DungeonRun, directory := DIRECTORY) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	if error != OK:
		return error
	_started_at = Time.get_ticks_msec()
	var utc := Time.get_datetime_string_from_system(true).replace(":", "-")
	var name := "%sZ-%d-%d" % [utc, OS.get_process_id(), Time.get_ticks_usec()]
	_path = directory.path_join(name + ".jsonl")
	var suffix := 1
	while FileAccess.file_exists(_path):
		_path = directory.path_join("%s-%d.jsonl" % [name, suffix])
		suffix += 1
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		return FileAccess.get_open_error()
	var metadata := {
		"kind": "run_start", "schema_version": SCHEMA_VERSION,
		"started_at_utc": Time.get_datetime_string_from_system(true) + "Z",
		"seed": str(run.rng.seed), "layout": "linear" if run.maze == null else "maze",
		"difficulty": run.difficulty, "character_id": run.archetype_id, "dungeon_id": run.rules.dungeon_id,
		"rooms": run.route.size() if run.maze == null else run.maze.level.rooms.size(),
	}
	if run.maze != null:
		metadata.level_seed = str(run.maze.level_seed)
		metadata.generator_version = int(run.maze.config.generator_version)
		metadata.generation = run.maze.generation
		metadata.room_revisits = run.maze.revisits_enabled
	if not append(metadata, _started_at):
		return ERR_FILE_CANT_WRITE
	capture(run)
	return OK

func capture(run: DungeonRun) -> void:
	if _file == null:
		run.record_history = false
		run.metrics_trace.clear()
		return
	var now := Time.get_ticks_msec()
	var recovery_id: String = "dim_stream" if run.maze == null else run.maze.config.recovery_event_id
	for event in run.metrics_trace:
		count_event(event, now, recovery_id)
		if not append(event, now):
			run.record_history = false
			break
	run.metrics_trace.clear()
	if run.phase in [Phase.WON, Phase.LOST]:
		end(run, "won" if run.phase == Phase.WON else "lost", now)

func set_paused(paused: bool) -> void:
	if _file == null or paused == (_paused_at >= 0):
		return
	var now := Time.get_ticks_msec()
	if paused:
		_paused_at = now
	else:
		_paused_ms += now - _paused_at
		_paused_at = -1
	append({"kind": "pause" if paused else "resume"}, now)

func finish(run: DungeonRun, reason: String) -> void:
	capture(run)
	end(run, reason, Time.get_ticks_msec())

func end(run: DungeonRun, result: String, now: int) -> void:
	if _file == null:
		return
	var last_room := run.current_room()
	var info := {
		"kind": "run_end", "result": result, "phase": Phase.find_key(run.phase),
		"room": run.progress_number(), "room_id": run.interaction_key(),
		"hp": run.hero.hp, "corruption": run.cards.count(RunChoices.CORRUPTION),
		"last_encounter": run.battle.enemy.id if run.battle != null else last_room.get("id", ""),
		"ended_at_utc": Time.get_datetime_string_from_system(true) + "Z",
		"boss": _boss, "counts": _counts, "progress": progress(run),
	}
	append(info, now)
	_file = null
	run.record_history = false

func progress(run: DungeonRun) -> Dictionary:
	var maze := run.maze
	var total := run.route.size() if maze == null else maze.level.rooms.size()
	var visited := run.room + 1 if maze == null else maze.visited_count
	var resolved := maxi(0, run.room - int(_counts.escapes) + int(run.phase == Phase.WON)) if maze == null else maze.resolved_count
	var steps := run.room if maze == null else maze.steps
	return {"rooms_total": total, "rooms_visited": visited, "rooms_resolved": resolved,
		"steps": steps, "repeat_steps": steps + 1 - visited, "explored_fraction": float(visited) / float(total)}

func count_event(event: Dictionary, now: int, recovery_id: String) -> void:
	match event.kind:
		"battle_started":
			_counts.battles_started += 1
			if event.boss and _boss.is_empty():
				_boss = {"id": event.id, "active_ms": active_time(now),
					"hp": event.hp, "corruption": event.corruption}
		"battle_won":
			_counts.battles_won += 1
		"escape":
			_counts.escapes += 1
		"event_enter":
			_counts.events_entered += 1
			if event.id == recovery_id:
				_counts.recovery_visits += 1
		"event":
			_counts.event_choices += 1
			if event.id == recovery_id:
				_counts.recovery_choices += 1
			_counts.healing_received += int(event.heal)
		"reward":
			_counts.rewards_claimed += 1
			_counts.healing_received += int(event.heal)

func pause_time(now: int) -> int:
	return _paused_ms + (now - _paused_at if _paused_at >= 0 else 0)

func active_time(now: int) -> int:
	return now - _started_at - pause_time(now)

func append(event: Dictionary, now: int) -> bool:
	var row := event.duplicate()
	row.active_ms = active_time(now)
	row.paused_ms = pause_time(now)
	row.elapsed_ms = now - _started_at
	_file.store_line(JSON.stringify(row))
	_file.flush()
	if _file.get_error() == OK:
		return true
	push_warning("Не вдалося записати історію забігу · " + _path)
	_file = null
	return false
