extends Node
class_name GameRootService

var ready_to_play := false
var preferences := GamePreferences.new()

func _ready() -> void:
	preferences.load_values()
	Localization.apply_locale(preferences.locale)
	ready_to_play = Registry.load_all()
	if not ready_to_play:
		push_warning(Registry.error)
