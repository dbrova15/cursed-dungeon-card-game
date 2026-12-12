class_name CatacombArt
extends RefCounted

const ART_PATH := "res://game/assets/art/catacombs/overgrown/%s.webp"
const NEUTRAL := preload("res://game/assets/art/catacombs/overgrown/stone.webp")

static func texture(id: String) -> Texture2D:
	if not id.is_empty():
		var file := ART_PATH % id
		if ResourceLoader.exists(file, "Texture2D"):
			return load(file) as Texture2D
	return NEUTRAL
