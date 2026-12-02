extends Node
class_name GameRootService

var ready_to_play := false

func _ready() -> void:
	ready_to_play = Registry.load_all()
