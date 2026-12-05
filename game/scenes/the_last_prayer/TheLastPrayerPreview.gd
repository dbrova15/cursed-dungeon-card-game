extends Control

const Prayer := preload("res://game/scenes/the_last_prayer/TheLastPrayer.gd")
const SHORTHAND := {
	KEY_C: [&"cape"], KEY_F: [&"fire"], KEY_S: [&"smoke"], KEY_E: [&"embers"],
	KEY_G: [&"fog_behind", &"fog_threshold", &"fog_floor"], KEY_L: [&"light"],
	KEY_B: [&"banners"], KEY_K: [&"candles"], KEY_H: [&"coals"], KEY_M: [&"gate_probe"], KEY_V: [&"bats"],
}

var _moving := true
var _toggles: Dictionary[StringName, bool] = {&"gate_probe": false, &"bats": false}
@onready var _scene: Prayer = $TheLastPrayer

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1:
			_scene.set_quality_preset(&"full")
		KEY_2:
			_scene.set_quality_preset(&"reduced")
		KEY_3:
			_scene.set_quality_preset(&"static")
		KEY_SPACE:
			_moving = not _moving
			_scene.set_motion_enabled(_moving)
		_:
			if not SHORTHAND.has(key.keycode):
				return
			for id: StringName in SHORTHAND[key.keycode]:
				var enabled: bool = not _toggles.get(id, true)
				_toggles[id] = enabled
				_scene.set_effect_enabled(id, enabled)
	get_viewport().set_input_as_handled()
