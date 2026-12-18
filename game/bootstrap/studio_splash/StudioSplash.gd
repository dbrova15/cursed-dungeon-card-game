extends Control

signal music_cued
signal completed

func cue_music() -> void:
	music_cued.emit()

func finish(animation_name: StringName) -> void:
	if animation_name == &"splash":
		completed.emit()
