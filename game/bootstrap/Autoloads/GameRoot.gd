extends Node
class_name GameRootService

var ready_to_play := false
var preferences := GamePreferences.new()
var audio_bus_base_db: Dictionary[StringName, float] = {}

func _ready() -> void:
	preferences.load_values()
	Localization.apply_locale(preferences.locale)
	for bus in GamePreferences.AUDIO_BUSES:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			audio_bus_base_db[bus] = AudioServer.get_bus_volume_db(index)
			apply_audio_volume(bus)
	ready_to_play = Registry.load_all()
	if not ready_to_play:
		push_warning(Registry.error)

func set_audio_volume(bus: StringName, percent: int, save_now := true) -> Error:
	var error := preferences.set_audio_volume(bus, percent, save_now)
	if error != ERR_INVALID_PARAMETER:
		apply_audio_volume(bus)
	return error

func apply_audio_volume(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0 or not audio_bus_base_db.has(bus):
		return
	var percent := preferences.audio_volume(bus)
	if percent > 0:
		var gain := float(percent) / GamePreferences.DEFAULT_VOLUME
		AudioServer.set_bus_volume_db(index, audio_bus_base_db[bus] + linear_to_db(gain))
	AudioServer.set_bus_mute(index, percent == 0)
