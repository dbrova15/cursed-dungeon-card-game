extends RefCounted

const Profile := preload("res://game/board/dice/DiceImpactProfile.gd")

var _touching := false
var _armed := true
var _previous_impulse := 0.0
var _next_tick := 0
var reason := &"separated"

func reset() -> void:
	_touching = false
	_armed = true
	_previous_impulse = 0.0
	_next_tick = 0
	reason = &"separated"

func separate() -> void:
	_touching = false
	_armed = true
	_previous_impulse = 0.0

func strength(impulse: float, closing_speed: float, tick: int, profile: Profile) -> float:
	var onset := not _touching
	_touching = true
	var peak := impulse >= profile.min_impulse and impulse >= _previous_impulse * profile.reimpact_ratio \
		and closing_speed >= profile.min_closing_speed * profile.rearm_ratio
	_previous_impulse = impulse
	if impulse < profile.min_impulse * profile.rearm_ratio \
			and closing_speed < profile.min_closing_speed * profile.rearm_ratio:
		_armed = true
	if tick < _next_tick:
		reason = &"cooldown"
		return -1.0
	if not (_armed or peak):
		reason = &"support"
		return -1.0

	var value := -1.0
	if impulse >= profile.min_impulse:
		value = normalize_strength(impulse, profile.min_impulse, profile.hard_impulse)
	elif (onset or _armed) and closing_speed >= profile.min_closing_speed:
		# GodotPhysics3D може ще не мати імпульсу на першому такті контакту.
		value = normalize_strength(closing_speed, profile.min_closing_speed, profile.hard_closing_speed)
	if value < 0.0:
		reason = &"below_threshold"
		return value

	_armed = false
	_next_tick = tick + maxi(1, roundi(profile.cooldown_seconds * Engine.physics_ticks_per_second))
	reason = &"onset" if onset else &"reimpact"
	return value

func normalize_strength(value: float, lower: float, upper: float) -> float:
	return clampf((value - lower) / maxf(upper - lower, 0.001), 0.0, 1.0)
