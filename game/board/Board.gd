extends Node3D

const DieBody := preload("res://game/board/dice/DiceBody.gd")
const DiceAudio := preload("res://game/board/dice/DicePhysicsAudio.gd")

signal landed(token: int)

@export_group("Кидок")
@export var launch_velocity := Vector3(7.1, 0.2, 0.0)
@export var launch_spin := Vector3(0.0, 0.0, -4.0)
@export_range(-180.0, 180.0, 0.5, "degrees") var launch_tilt := 92.0
@export_range(0.5, 4.0, 0.05, "suffix:s") var max_roll_seconds := 2.15
@export_range(0.05, 0.5, 0.01, "suffix:s") var settle_seconds := 0.10
@export_range(0.1, 4.0, 0.05) var face_guidance := 1.65
@export var sound_enabled := true

@onready var die: DieBody = $Platform/Die
@onready var dice_audio: DiceAudio = $DiceAudio
@onready var start: Marker3D = $Platform/Start
@onready var result: Label3D = $Platform/Finish/Result

var active_token := -1
var _face := 1
var _elapsed := 0.0
var _settled := 0.0
var _sound_paused := false

func _ready() -> void:
	set_physics_process(false)

func roll(face: int, token: int) -> void:
	if face < 1 or face > DieBody.FACE_ROTATIONS.size() or token < 0 or token == active_token:
		return
	if active_token >= 0:
		cancel_roll()
	active_token = token
	_face = face
	_elapsed = 0.0
	_settled = 0.0
	result.hide()
	die.show()
	var pose := start.global_transform
	pose.basis = pose.basis * Basis(Vector3.BACK, deg_to_rad(launch_tilt)) * die.face_basis(face)
	die.launch(pose, start.global_basis * launch_velocity, start.global_basis * launch_spin, token)
	set_physics_process(true)

func finish_external(token: int) -> void:
	if token == active_token:
		finish(true, false)
		dice_audio.stop_voices()

func cancel_roll() -> void:
	active_token = -1
	set_physics_process(false)
	die.stop_roll()
	dice_audio.stop_voices()

func set_sound_paused(paused: bool) -> void:
	_sound_paused = paused
	if paused:
		dice_audio.stop_voices()

func _physics_process(delta: float) -> void:
	_elapsed += delta
	var outside := absf(die.position.x) > 6.28 or absf(die.position.z) > 6.28 or die.position.y < -0.5
	if outside or _elapsed >= max_roll_seconds:
		finish(true)
		return
	var face_aligned := die.upwards_alignment(_face) >= 0.995
	var slow := die.linear_velocity.length_squared() <= 0.24 and die.angular_velocity.length_squared() <= 0.36
	_settled = _settled + delta if face_aligned and slow and die.position.y < 0.60 else 0.0
	if _settled >= settle_seconds:
		finish(false)
	elif _elapsed >= 0.58 and die.position.y <= 0.83 and die.linear_velocity.length_squared() < 4.41:
		guide_face(face_aligned)

func guide_face(aligned: bool) -> void:
	var normal := die.face_normal(_face)
	var tilt_axis := normal.cross(Vector3.UP)
	if not aligned and tilt_axis.length_squared() < 0.001:
		tilt_axis = Vector3.FORWARD * 0.35
	var damping := die.angular_velocity.slide(Vector3.UP) * 0.24
	die.apply_torque(tilt_axis * face_guidance - damping)

func finish(show_number: bool, notify := true) -> void:
	var token := active_token
	active_token = -1
	set_physics_process(false)
	die.stop_roll()
	if show_number:
		die.hide()
		result.text = str(_face)
		result.show()
	if notify:
		landed.emit(token)

func _on_die_impact(token: int, tick: int, contact_usec: int, position: Vector3, strength: float) -> void:
	if sound_enabled and not _sound_paused and token == active_token:
		dice_audio.play_impact(token, tick, contact_usec, position, strength)
