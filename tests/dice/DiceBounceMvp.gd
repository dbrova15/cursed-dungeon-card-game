extends Node

const BoardScene := preload("res://game/board/Board3D.tscn")
const BoardView := preload("res://game/board/Board.gd")
const GROUND_BAND := 0.025

var _board: BoardView
var _failures := 0
var _checks := 0
var _token := 0
var _stone_contact := false

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	_board = BoardScene.instantiate()
	add_child(_board)
	_board.sound_enabled = false
	_board.die.collect_metrics = true
	_board.die.contact_evaluated.connect(record_stone_contact)
	var normal_peaks := Vector2(INF, 0.0)
	for face in range(1, 7):
		var normal := await observe_roll(face)
		check(normal.rebounds >= 2 and normal.rebounds <= 3, "Штатний кидок має від двох до трьох відскоків")
		check(normal.peak >= 0.30 and normal.inside, "Пружний відскок відбувається в межах поля")
		check(normal.first_contact_x < -1.5 and normal.final_x > 1.0,
			"Кубик падає в лівій частині поля й після відскоків зупиняється правіше центра")
		check(normal.first_drop >= 0.60, "Перед першим контактом кубик виразно падає на камінь")
		check(heights_decrease(normal.rebound_heights), "Висота кожного наступного відскоку зменшується")
		check(not _board.result.visible and _board.die.upwards_alignment(face) >= 0.995,
			"Кубик показує задану грань %d" % face)
		normal_peaks.x = minf(normal_peaks.x, normal.peak)
		normal_peaks.y = maxf(normal_peaks.y, normal.peak)

	var material := _board.die.physics_material_override.duplicate() as PhysicsMaterial
	material.bounce = 0.95
	_board.die.physics_material_override = material
	_board.start.position = Vector3(0.0, 1.0, 0.0)
	_board.launch_velocity = Vector3.ZERO
	_board.launch_spin = Vector3.ZERO
	_board.launch_tilt = 0.0
	_board.max_roll_seconds = 4.0
	var high := await observe_roll(1)
	check(high.rebounds == 3 and high.inside and not _board.result.visible,
		"За надмірної пружності четвертого відскоку немає")

	_board.start.position = Vector3(-4.7, 2.1, -3.8)
	_board.launch_velocity = Vector3(-20.0, 1.2, -16.0)
	_board.launch_spin = Vector3(7.0, 3.0, -9.0)
	_board.launch_tilt = 31.0
	var edge := await observe_roll(4)
	check(edge.max_extent >= 6.05 and edge.inside and edge.rebounds <= 3,
		"Швидкий кидок у кут випробовує межі, корпус лишається на полі")
	check(_board.result.text == "4" if _board.result.visible else _board.die.upwards_alignment(4) >= 0.995,
		"Кидок у кут завершується заданим результатом")
	print("Кубик · штатний пік %.3f–%.3f · надмірна пружність %d відскоки · межа в куті %.3f" % [
		normal_peaks.x, normal_peaks.y, high.rebounds, edge.max_extent])
	print("Межі та відскоки · перевірок %d · помилок %d" % [_checks, _failures])
	_board.queue_free()
	get_tree().quit(int(_failures > 0))

func observe_roll(face: int) -> Dictionary:
	_token += 1
	_stone_contact = false
	_board.roll(face, _token)
	var shape: BoxShape3D = _board.die.get_node("CollisionShape3D").shape
	var stone: CollisionShape3D = _board.get_node("Platform/Stone/CollisionShape3D")
	var field: BoxShape3D = stone.shape
	var ground := stone.position.y + stone.get_parent_node_3d().position.y + field.size.y * 0.5
	var touched := false
	var first_contact_x := 0.0
	var launch_apex := _board.die.position.y
	var first_drop := 0.0
	var rebound_heights := PackedFloat32Array()
	var airborne := false
	var rebounds := 0
	var peak := 0.0
	var inside := true
	var max_extent := 0.0
	for frame in ceili(_board.max_roll_seconds * Engine.physics_ticks_per_second) + 10:
		if _board.active_token < 0:
			break
		await get_tree().physics_frame
		var pose := _board.die.transform
		var half := shape.size * 0.5
		var extents := pose.basis.x.abs() * half.x + pose.basis.y.abs() * half.y + pose.basis.z.abs() * half.z
		var gap := pose.origin.y - extents.y - ground
		inside = inside and (absf(pose.origin.x) + extents.x <= field.size.x * 0.5
			and absf(pose.origin.z) + extents.z <= field.size.z * 0.5)
		max_extent = maxf(max_extent, maxf(absf(pose.origin.x) + extents.x, absf(pose.origin.z) + extents.z))
		if _stone_contact and not touched:
			first_contact_x = pose.origin.x
			first_drop = launch_apex - pose.origin.y
			touched = true
		elif not touched:
			launch_apex = maxf(launch_apex, pose.origin.y)
		if gap <= GROUND_BAND:
			airborne = false
		elif touched:
			peak = maxf(peak, gap)
			if not airborne:
				airborne = true
				rebounds += 1
				rebound_heights.append(gap)
			else:
				var latest := rebound_heights.size() - 1
				rebound_heights[latest] = maxf(rebound_heights[latest], gap)
	check(_board.active_token == -1, "Фізичний кидок завершується в межах заданого часу")
	return {
		"rebounds": rebounds, "peak": peak, "inside": inside, "max_extent": max_extent,
		"first_contact_x": first_contact_x, "first_drop": first_drop,
		"final_x": _board.die.position.x, "rebound_heights": rebound_heights,
	}

func record_stone_contact(token: int, _tick: int, _points: int, _collider: int,
		_strength: float, _reason: StringName, _elapsed_usec: int) -> void:
	if token == _token:
		_stone_contact = true

func heights_decrease(heights: PackedFloat32Array) -> bool:
	if heights.size() < 2:
		return false
	for index in range(1, heights.size()):
		if heights[index] >= heights[index - 1]:
			return false
	return true

func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)
