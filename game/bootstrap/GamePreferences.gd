class_name GamePreferences
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "preferences"
const DEFAULT_DIFFICULTY := "normal"

var locale := Localization.DEFAULT_LOCALE
var difficulty_id := DEFAULT_DIFFICULTY
var settings_path: String

func _init(path: String = DEFAULT_PATH) -> void:
	settings_path = path

func load_values() -> void:
	locale = Localization.DEFAULT_LOCALE
	difficulty_id = DEFAULT_DIFFICULTY
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	var saved_locale: Variant = config.get_value(SECTION, "locale", locale)
	var saved_difficulty: Variant = config.get_value(SECTION, "difficulty_id", difficulty_id)
	if saved_locale is String and saved_locale in Localization.LOCALES:
		locale = saved_locale
	if saved_difficulty is String and saved_difficulty in ContentCheck.PROFILES:
		difficulty_id = saved_difficulty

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

func save_values() -> Error:
	var config := ConfigFile.new()
	config.set_value(SECTION, "locale", locale)
	config.set_value(SECTION, "difficulty_id", difficulty_id)
	var temporary_path := settings_path + ".tmp"
	var error := config.save(temporary_path)
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, settings_path)
	if error != OK and FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(temporary_path)
	return error
