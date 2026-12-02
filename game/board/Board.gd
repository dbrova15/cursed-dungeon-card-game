extends Node3D

signal landed(token: int)
@export_range(0.1,2.0) var roll_seconds := 0.7
const FACES := [Vector3.ZERO, Vector3(0,0,90), Vector3(-90,0,0), Vector3(90,0,0), Vector3(0,0,-90), Vector3(180,0,0)]
var motion: Tween

func roll(face: int, token: int) -> void:
	if motion:
		motion.kill()
	$Platform/Die.position = $Platform/Start.position
	$Platform/Die.rotation = Vector3.ZERO
	motion = create_tween().set_parallel()
	motion.tween_property($Platform/Die,"position",$Platform/Finish.position,roll_seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property($Platform/Die,"rotation_degrees",FACES[face-1] + Vector3(360,0,360),roll_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.chain().tween_callback(func(): landed.emit(token))
