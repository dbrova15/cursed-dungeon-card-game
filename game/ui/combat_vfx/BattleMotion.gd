extends Resource

enum Form { SLASH, THRUST, BASH, GUARD, STEP, CHAIN, FANG, MIST, BONE, HEX }

@export var form := Form.SLASH
@export var axis := Vector2(1.0, 0.74)
@export_range(0.35, 2.0, 0.01) var force := 1.0
@export var recoil := Vector2.ZERO
@export var tint := Color("e5dfd1")
