class_name CharacterCatalog
extends RefCounted

const DEFAULT_ID := "oathbearer"
const CHARACTER_COUNT := 6
const TEXT_FIELDS := ["display_name", "role", "description", "biography", "play_style", "gameplay_features"]
const ART_FIELDS := ["portrait_path", "full_art_path"]

static func validate(data: Dictionary, archetypes: Dictionary) -> String:
	var entries: Variant = data.get("characters")
	if entries is not Array or entries.size() != CHARACTER_COUNT:
		return "characters"
	var seen := {}
	for entry in entries:
		if entry is not Dictionary or not ContentCheck.nonempty_string(entry.get("id")):
			return "id"
		var id: String = entry.id
		if seen.has(id) or entry.get("available_in_demo") is not bool:
			return id + ".id/available_in_demo"
		if entry.available_in_demo and not archetypes.has(id):
			return id + ".archetype"
		for field: String in TEXT_FIELDS:
			if not ContentCheck.nonempty_string(entry.get(field)):
				return id + "." + field
		for field: String in ART_FIELDS:
			if not ContentCheck.nonempty_string(entry.get(field)) or not ResourceLoader.exists(entry[field], "Texture2D"):
				return id + "." + field
		seen[id] = entry.available_in_demo
	return "" if seen.get(DEFAULT_ID, false) else DEFAULT_ID
