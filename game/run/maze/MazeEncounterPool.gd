extends RefCounted

const Profile := preload("res://game/run/maze/MazeProfile.gd")

var rng := RandomNumberGenerator.new()
var enemies: Array[String] = []
var events: Array[String] = []
var enemy_deck: Array[String] = []
var event_deck: Array[String] = []
var reserve_enemy := ""
var corridor_used := false
var allow_risky := false

func _init(rules: Dictionary, seed_value: int, risky: bool) -> void:
	rng.seed = seed_value
	allow_risky = risky
	enemies.assign(rules.enemies)
	enemies.sort()
	reserve_enemy = enemies.pop_at(rng.randi_range(0, enemies.size() - 1))
	events.assign(rules.events)
	events.erase(rules.maze.recovery_event_id)
	events.erase(Profile.CORRIDOR_ID)
	events.sort()

func enemy() -> String:
	return draw(enemies, enemy_deck)

func event(risky: bool) -> String:
	if risky == allow_risky and not corridor_used \
			and rng.randi_range(0, event_deck.size() if not event_deck.is_empty() else events.size()) == 0:
		corridor_used = true
		return Profile.CORRIDOR_ID
	return draw(events, event_deck)

func draw(pool: Array[String], deck: Array[String]) -> String:
	if deck.is_empty():
		deck.assign(RouteGenerator.sample(pool, pool.size(), rng))
	return deck.pop_back()
