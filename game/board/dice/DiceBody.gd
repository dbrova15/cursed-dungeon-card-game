extends RigidBody3D

const Profile := preload("res://game/board/dice/DiceImpactProfile.gd")
const Detector := preload("res://game/board/dice/DiceContactDetector.gd")
const MAX_REBOUNDS := 3
const GROUND_CLEARANCE := 0.025
const FIELD_CLEARANCE := 0.10
const FACE_ROTATIONS := [Vector3.ZERO, Vector3(0, 0, 90), Vector3(-90, 0, 0),
	Vector3(90, 0, 0), Vector3(0, 0, -90), Vector3(180, 0, 0)]

signal impact(token: int, tick: int, contact_usec: int, position: Vector3, strength: float)
signal contact_evaluated(token: int, tick: int, point_count: int, collider_id: int,
	strength_value: float, reason: StringName, elapsed_usec: int)

@export var profile: Profile
@export var stone_surface: CollisionShape3D

@onready var _shape: BoxShape3D = $CollisionShape3D.shape

var collect_metrics := false
var roll_token := -1
var _detector := Detector.new()
var _previous_linear := Vector3.ZERO
var _previous_angular := Vector3.ZERO
var _previous_center := Vector3.ZERO
var _stone_height := -INF
var _rebounds := 0
var _rebounding := false

func launch(pose: Transform3D, velocity: Vector3, spin: Vector3, token: int) -> void:
	freeze = true
	global_transform = pose
	reset_physics_interpolation()
	linear_velocity = velocity
	angular_velocity = spin
	_previous_linear = velocity
	_previous_angular = spin
	_previous_center = pose.origin
	_stone_height = -INF
	_rebounds = 0
	_rebounding = false
	_detector.reset()
	roll_token = token
	freeze = false
	sleeping = false

func stop_roll() -> void:
	roll_token = -1
	_detector.reset()
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

func face_basis(face: int) -> Basis:
	return Basis.from_euler(FACE_ROTATIONS[face - 1] * (PI / 180.0))

func upwards_alignment(face: int) -> float:
	return face_normal(face).dot(Vector3.UP)

func face_normal(face: int) -> Vector3:
	return global_basis * (face_basis(face).inverse() * Vector3.UP)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if roll_token < 0:
		return
	var start_usec := Time.get_ticks_usec() if collect_metrics else 0
	var impulse := 0.0
	var speed := 0.0
	var position := Vector3.ZERO
	var best_point_score := -1.0
	var count := 0
	var collider_id := 0
	for index in state.get_contact_count():
		var collider := state.get_contact_collider_object(index) as StaticBody3D
		if collider == null or not collider.is_in_group(&"dice_stone"):
			continue
		collider_id = state.get_contact_collider_id(index)
		count += 1
		# У чинному GodotPhysics3D нормаль контакту з каменем уже має світові осі.
		var normal := state.get_contact_local_normal(index)
		var point := state.get_contact_local_position(index)
		var normal_impulse := absf(state.get_contact_impulse(index).dot(normal))
		var prior_velocity := _previous_linear + _previous_angular.cross(point - _previous_center)
		var closing := maxf(0.0, -(prior_velocity - state.get_contact_collider_velocity_at_position(index)).dot(normal))
		impulse += normal_impulse
		speed = maxf(speed, closing)
		var point_score := normal_impulse if normal_impulse > 0.0 else closing * 0.01
		if point_score > best_point_score:
			best_point_score = point_score
			position = state.get_contact_collider_position(index)
	if count > 0:
		_stone_height = position.y
	var half := _shape.size * 0.5
	var basis := state.transform.basis
	var extents := basis.x.abs() * half.x + basis.y.abs() * half.y + basis.z.abs() * half.z
	keep_inside_field(state, extents)
	limit_rebounds(state, extents.y)
	_previous_linear = state.linear_velocity
	_previous_angular = state.angular_velocity
	_previous_center = state.transform.origin + state.center_of_mass
	if profile == null:
		return
	if count == 0:
		_detector.separate()
		return
	var tick := Engine.get_physics_frames()
	var level := _detector.strength(impulse, speed, tick, profile)
	if level >= 0.0:
		impact.emit(roll_token, tick, start_usec, position, level)
	if collect_metrics:
		contact_evaluated.emit(roll_token, tick, count, collider_id, level,
			_detector.reason, Time.get_ticks_usec() - start_usec)

func limit_rebounds(state: PhysicsDirectBodyState3D, half_height: float) -> void:
	if _stone_height == -INF:
		return
	var pose := state.transform
	var ground_gap := pose.origin.y - half_height - _stone_height
	if ground_gap <= GROUND_CLEARANCE:
		_rebounding = false
	elif _rebounding:
		return
	elif _rebounds < MAX_REBOUNDS:
		_rebounds += 1
		_rebounding = true
		return
	if _rebounds < MAX_REBOUNDS:
		return

	# Після третього приземлення прибираємо підскок, залишаючи обертання вздовж каменю.
	var velocity := state.linear_velocity
	if velocity.y > 0.0:
		velocity.y = 0.0
		state.linear_velocity = velocity
	if ground_gap > GROUND_CLEARANCE:
		pose.origin.y -= ground_gap
		state.transform = pose

func keep_inside_field(state: PhysicsDirectBodyState3D, extents: Vector3) -> void:
	if stone_surface == null:
		return
	var field := stone_surface.shape as BoxShape3D
	if field == null:
		return
	var pose := state.transform
	var center := stone_surface.global_position
	var offset := pose.origin - center
	var max_x := maxf(0.0, field.size.x * 0.5 - extents.x - FIELD_CLEARANCE)
	var max_z := maxf(0.0, field.size.z * 0.5 - extents.z - FIELD_CLEARANCE)
	var excess_x := offset.x - clampf(offset.x, -max_x, max_x)
	var excess_z := offset.z - clampf(offset.z, -max_z, max_z)
	if is_zero_approx(excess_x) and is_zero_approx(excess_z):
		return

	# Швидкий удар кутом може частково пройти крізь бортик за один такт.
	pose.origin -= Vector3(excess_x, 0.0, excess_z)
	state.transform = pose
	var velocity := state.linear_velocity
	if velocity.x * excess_x > 0.0:
		velocity.x = 0.0
	if velocity.z * excess_z > 0.0:
		velocity.z = 0.0
	state.linear_velocity = velocity
