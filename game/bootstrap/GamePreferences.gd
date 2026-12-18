class_name GamePreferences
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "preferences"
const AUDIO_SECTION := "audio"
const DEFAULT_DIFFICULTY := "normal"
const DEFAULT_VOLUME := 100
const AUDIO_BUSES: Array[StringName] = [&"Master", &"Music", &"Ambience", &"SFX", &"UI"]

var locale := Localization.DEFAULT_LOCALE
var difficulty_id := DEFAULT_DIFFICULTY
var settings_path: String
var audio_volumes: Dictionary[StringName, int] = {}

func _init(path: String = DEFAULT_PATH) -> void:
	settings_path = path

func load_values() -> void:
	locale = Localization.DEFAULT_LOCALE
	difficulty_id = DEFAULT_DIFFICULTY
	audio_volumes.clear()
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	var saved_locale: Variant = config.get_value(SECTION, "locale", locale)
	var saved_difficulty: Variant = config.get_value(SECTION, "difficulty_id", difficulty_id)
	if saved_locale is String and saved_locale in Localization.LOCALES:
		locale = saved_locale
	if saved_difficulty is String and saved_difficulty in ContentCheck.PROFILES:
		difficulty_id = saved_difficulty
	for bus in AUDIO_BUSES:
		var saved_volume: Variant = config.get_value(AUDIO_SECTION, bus, DEFAULT_VOLUME)
		if saved_volume is int and saved_volume >= 0 and saved_volume <= DEFAULT_VOLUME:
			audio_volumes[bus] = saved_volume

func set_language(value: String) -> Error:
	if value not in Localization.LOCALES:
		return ERR_INVALID_PARAMETER
	if locale == value:
		return OK
	locale = value
	return save_values()

func set_difficulty(value: String) -> Error:
	if value not in ContentCheck.PROFILES:
		return ERR_INVALID_PARAMETER
	if difficulty_id == value:
		return OK
	difficulty_id = value
	return save_values()

func audio_volume(bus: StringName) -> int:
	return audio_volumes.get(bus, DEFAULT_VOLUME)

func set_audio_volume(bus: StringName, value: int, save_now := true) -> Error:
	if bus not in AUDIO_BUSES or value < 0 or value > DEFAULT_VOLUME:
		return ERR_INVALID_PARAMETER
	audio_volumes[bus] = value
	return save_values() if save_now else OK

func save_values() -> Error:
	var config := ConfigFile.new()
	config.set_value(SECTION, "locale", locale)
	config.set_value(SECTION, "difficulty_id", difficulty_id)
	for bus in AUDIO_BUSES:
		config.set_value(AUDIO_SECTION, bus, audio_volume(bus))
	var temporary_path := settings_path + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, settings_path)
	if error != OK and FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(temporary_path)
	return error
