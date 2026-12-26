extends Node

const Level := preload("res://game/run/maze/MazeLevel.gd")
const Validator := preload("res://game/run/maze/MazeValidator.gd")
const Profile := preload("res://game/run/maze/MazeProfile.gd")

const Fallback := preload("res://game/run/maze/MazeFallback.gd")

var checks := 0
var failed := 0

func _ready() -> void:
	var rules := Registry.get_dungeon("cursed_dungeon")
	var config: Dictionary = rules.maze
	check(Profile.layout(rules) == Profile.LINEAR and Profile.layout({}) == Profile.LINEAR, "linear за замовчуванням")
	check(Profile.layout(rules, "maze") == Profile.MAZE and Profile.layout(rules, "other") == "", "явний вибір режиму")
	check(Profile.validate(rules, Registry.enemies_by_id, Registry.events_by_id) == "", "профіль демо")
	var invalid := rules.duplicate(true)
	invalid.maze.room_count_max = 50
	check(Profile.validate(invalid, Registry.enemies_by_id, Registry.events_by_id) == "maze.limits"
		and Profile.layout(invalid) == Profile.LINEAR, "помилка профілю ізольована від linear")
	invalid = rules.duplicate(true)
	invalid.maze.recovery_event_id = "forgotten_diary"
	check(Profile.validate(invalid, Registry.enemies_by_id, Registry.events_by_id) == "maze.recovery_event_id",
		"відхилення події без лікування")
	invalid = rules.duplicate(true)
	invalid.maze.grid_width = 7.5
	check(Profile.validate(invalid, Registry.enemies_by_id, Registry.events_by_id) == "maze.grid_width", "дробова сітка")

	verify_graphs(config)
	print("Валідація лабіринту · перевірок %d · помилок %d" % [checks, failed])
	get_tree().quit(int(failed > 0))

func verify_graphs(config: Dictionary) -> void:
	var sample := Fallback.build(true)
	var result := Validator.validate(sample, config, true)
	check(result.get("metrics", {}) == {"rooms": 18, "loops": 1, "shortest_route_rooms": 11,
		"junctions": 5, "dead_ends": 3, "min_regular_battles": 6}, "метрики еталона")
	check(Validator.validate(sample, config, false).error == "room_roll", "Easy відхиляє d6=6")

	sample.edges.append(sample.edges[0])
	check(Validator.validate(sample, config, true).error == "edge", "дубль проходу")
	sample.edges.pop_back()
	sample.connect_cells(Vector2i(1, 6), Vector2i(2, 5))
	check(Validator.validate(sample, config, true).error == "edge_distance", "діагональ")
	sample.edges.pop_back()
	sample.add_room(Vector2i(7, 7), Level.EVENT, 4)
	check(Validator.validate(sample, config, true).error == "coordinates", "координати поза сіткою")
	sample.rooms.erase(Level.room_id(Vector2i(7, 7)))
	sample.add_room(Vector2i.ZERO, Level.EVENT, 4)
	check(Validator.validate(sample, config, true).error == "disconnected", "ізольована кімната")

	sample = Fallback.build(true)
	var strict := config.duplicate()
	strict.shortest_route_rooms_min = 12
	check(Validator.validate(sample, strict, true).error == "shortest_route", "надто короткий шлях")
	sample.edges.erase(Level.edge(Level.room_id(Vector2i(1, 5)), Level.room_id(Vector2i(1, 4))))
	sample.add_room(Vector2i(5, 4), Level.EVENT, 4)
	sample.connect_cells(Vector2i(6, 4), Vector2i(5, 4))
	sample.connect_cells(Vector2i(5, 4), Vector2i(5, 3))
	check(Validator.validate(sample, config, true).error == "no_alternate_route", "цикл лише у бічній гілці")

	sample = Fallback.build(true)
	sample.add_room(Vector2i(1, 6), Level.EVENT, 4)
	sample.add_room(Vector2i(1, 5), Level.EVENT, 4)
	sample.add_room(Vector2i(2, 5), Level.ENEMY, 1)
	check(Validator.validate(sample, config, true).error == "min_regular_battles", "обхід з меншою кількістю боїв")

	sample = Fallback.build(true)
	sample.add_room(Vector2i(3, 4), Level.EVENT, 4)
	sample.add_room(Vector2i(2, 5), Level.RECOVERY)
	check(Validator.validate(sample, config, true).error == "recovery_bypass", "обхід відновлення")
	strict = config.duplicate()
	strict.require_recovery_on_all_boss_routes = false
	check(Validator.validate(sample, strict, true).error == "", "опційна гарантія відновлення")


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(description)
