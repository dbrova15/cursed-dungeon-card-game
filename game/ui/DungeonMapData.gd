extends RefCounted

static func from_run(run: DungeonRun) -> Dictionary:
	var character: Dictionary = {}
	for entry in Registry.character_options:
		if entry.id == run.archetype_id:
			character = entry
			break
	return {
		"map": run.get_visible_map(),
		"character": character,
		"hp": run.hero.hp,
		"max_hp": run.hero.hp_max,
		"blight": run.cards.count(RunChoices.CORRUPTION),
		"oath": run.oath.get("id", ""),
		"visited": run.maze.visited_count,
		"total": run.maze.level.rooms.size(),
	}
