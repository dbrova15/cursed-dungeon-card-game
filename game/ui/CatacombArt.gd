class_name CatacombArt
extends RefCounted

const ART_PATH := "res://game/assets/art/catacombs/overgrown/%s.webp"
const NEUTRAL := preload("res://game/assets/art/catacombs/overgrown/stone.webp")

const ENEMY_ACTION_PLACEHOLDER := "action_iron_knot"
const HERO_PLACEHOLDERS := [
	"lab_counterstrike", "lab_decisive_charge", "lab_injuring_strike", "lab_break_stance",
	"lab_deep_cut", "lab_interrupting_strike", "lab_piercing_strike",
]

static func card_art_id(id: String) -> String:
	if id in HERO_PLACEHOLDERS:
		return "corruption"
	if id == ENEMY_ACTION_PLACEHOLDER:
		return "vow"
	return id

static func texture(id: String) -> Texture2D:
	if not id.is_empty():
		var file := ART_PATH % id
		if ResourceLoader.exists(file, "Texture2D"):
			return load(file) as Texture2D
	return NEUTRAL
