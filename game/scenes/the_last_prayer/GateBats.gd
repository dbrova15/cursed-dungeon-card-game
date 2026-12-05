extends Node2D

const SEPARATION_PASSES := 3
const Bat := preload("res://game/scenes/the_last_prayer/GateBat.gd")
const CHASE_SEQUENCE: Array[Vector2i] = [
	Vector2i(2, 0), Vector2i(7, 1), Vector2i(3, 6),
	Vector2i(5, 0), Vector2i(4, 2), Vector2i(8, 3),
]

@export_range(0.0, 10.0, 0.1, "suffix:s") var first_pass_delay: float = 3.3
@export_range(1.0, 10.0, 0.1, "suffix:s") var inter_pass_pause: float = 3.0
@export_range(2.0, 8.0, 0.1, "suffix:s") var flight_duration: float = 6.4
@export_range(12.0, 40.0, 1.0, "suffix:px") var separation_distance: float = 28.0
@export var local_drift: Vector2 = Vector2(9.0, 7.0)
@export_range(8.0, 60.0, 1.0, "suffix:px") var heading_sample_distance: float = 32.0
@export_range(0.65, 2.0, 0.05, "suffix:s") var chase_interval: float = 1.05
@export_range(0.0, 24.0, 1.0, "suffix:px") var chase_arc: float = 15.0

var _bats: Array[Bat] = []
var _formation := PackedVector2Array()
var _offsets := PackedVector2Array()
var _slot_members := PackedInt32Array()
var _chases: Array[Vector2i] = []

@onready var _outbound_path: Path2D = $Outbound
@onready var _return_path: Path2D = $Return
@onready var _flock: Node2D = $Flock

func _ready() -> void:
	for child in _flock.get_children():
		var bat := child as Bat
		if bat == null:
			continue
		_bats.append(bat)
		_formation.append(bat.position)
	_offsets.resize(_bats.size())
	_slot_members.resize(_bats.size())
	for pair in CHASE_SEQUENCE:
		if maxi(pair.x, pair.y) < _bats.size():
			_chases.append(pair)
	_flock.hide()

func sample(scene_time: float, animated_profile: bool) -> void:
	var elapsed := scene_time - first_pass_delay
	var pass_period := flight_duration + inter_pass_pause
	var cycle_time := fposmod(elapsed, 2.0 * pass_period)
	var returning := cycle_time >= pass_period
	var pass_time := fposmod(cycle_time, pass_period)
	_flock.visible = animated_profile and elapsed >= 0.0 and pass_time < flight_duration
	if not _flock.visible:
		return

	var path := _return_path if returning else _outbound_path
	var length := path.curve.get_baked_length()
	var distance := pass_time / flight_duration * length
	var behind := path.curve.sample_baked(maxf(0.0, distance - heading_sample_distance), true)
	var ahead := path.curve.sample_baked(minf(length, distance + heading_sample_distance), true)
	var heading := (path.transform.basis_xform(ahead - behind)).normalized()
	_flock.position = path.transform * path.curve.sample_baked(distance, true)

	var center := _sample_formation(pass_time, returning)
	var bank := heading.y * (-0.73 if returning else 0.73)
	for index in _bats.size():
		var bat := _bats[index]
		var offset := _offsets[index] - center
		var individual_bank := clampf(bank + sin(pass_time * 3.2 + 1.67 * index) * 0.42, -1.0, 1.0)
		bat.position = offset
		bat.rotation = individual_bank * 0.63
		bat.sample(pass_time + 0.137 * index, individual_bank)

func _sample_formation(time: float, returning: bool) -> Vector2:
	var spread := Vector2(0.96 + 0.11 * sin(time * 1.65 + 0.15), 0.94 + 0.14 * sin(time * 1.34 - 0.3))
	_place_chasers(time, returning, spread)
	var center := Vector2.ZERO
	for index in _bats.size():
		var phase := time * (1.7 + 0.21 * index) + 1.83 * index
		_offsets[index] += Vector2(sin(phase), cos(phase * 0.83)) * local_drift
		center += _offsets[index]
	# Парні поправки зберігають центр зграї на кривій.
	for pass_index in SEPARATION_PASSES:
		_separate_neighbors()
	return center / float(maxi(1, _bats.size()))

func _place_chasers(time: float, returning: bool, spread: Vector2) -> void:
	for index in _bats.size():
		_slot_members[index] = index
	var completed := floori(time / chase_interval)
	var start := floori(_chases.size() * 0.5) if returning else 0
	# Відновлюємо зайняті місця з локального часу, щоб пауза й перемотування давали той самий кадр.
	if not _chases.is_empty():
		for step in completed:
			var swap := _chases[(start + step) % _chases.size()]
			var first := _slot_members[swap.x]
			_slot_members[swap.x] = _slot_members[swap.y]
			_slot_members[swap.y] = first
	for slot in _formation.size():
		_offsets[_slot_members[slot]] = _formation[slot] * spread
	if _chases.is_empty():
		return
	var pair := _chases[(start + completed) % _chases.size()]
	var from := _formation[pair.x] * spread
	var to := _formation[pair.y] * spread
	var tangent := (to - from).orthogonal().normalized() * chase_arc
	var progress := fposmod(time, chase_interval) / chase_interval
	var lead := _ease_chase(progress / 0.90)
	var follow := _ease_chase((progress - 0.16) / 0.84)
	_offsets[_slot_members[pair.x]] = from.lerp(to, lead) + tangent * sin(lead * PI)
	_offsets[_slot_members[pair.y]] = to.lerp(from, follow) - tangent * sin(follow * PI)

func _ease_chase(progress: float) -> float:
	# Швидкість і прискорення поправки плавно згасають на кінцях обгону.
	var t := clampf(progress, 0.0, 1.0)
	return t * t * t * (t * (6.0 * t - 15.0) + 10.0)

func _separate_neighbors() -> void:
	for i in _offsets.size():
		for j in range(i + 1, _offsets.size()):
			var between := _offsets[j] - _offsets[i]
			var gap := between.length()
			if gap < separation_distance:
				var direction := between / gap if gap > 0.001 else Vector2.RIGHT
				var push := direction * (separation_distance - gap) * 0.5
				_offsets[i] -= push
				_offsets[j] += push
