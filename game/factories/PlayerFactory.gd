extends RefCounted
class_name PlayerFactory

## Creates PlayerState from archetype definition in Registry.
## Returns Dictionary:
## {
##   "player": PlayerState,
##   "starting_deck": Array[Dictionary], # { "card_id": String, "count": int }
##   "starting_oath_id": String
## }
static func create_from_archetype(registry: RegistryService, archetype_id: String) -> Dictionary:
	var result := {
		"player": null,
		"starting_deck": [],
		"starting_oath_id": ""
	}

	# --- 1) Fetch archetype definition ---
	var archetype: Dictionary = registry.get_player_archetype(archetype_id)
	if archetype.is_empty():
		push_error("PlayerFactory: archetype not found: %s" % archetype_id)
		return result

	# --- 2) Read base stats (with safe defaults) ---
	var base_stats: Dictionary = archetype.get("base_stats", {})
	var base_hp: int = int(base_stats.get("hp", 40))
	var base_energy: int = int(base_stats.get("energy_per_turn", 3))
	var base_corruption: int = int(base_stats.get("corruption", 0))

	# --- 3) Create runtime PlayerState ---
	var player := PlayerState.new()

	player.hp_max = base_hp
	player.hp = base_hp

	player.energy_max = base_energy
	player.energy = base_energy

	player.block = 0
	player.corruption = base_corruption

	player.phase = PlayerState.Phase.EXPLORE

	# --- 4) Apply starting statuses (MVP: dictionary of int values) ---
	var starting_statuses: Dictionary = archetype.get("starting_statuses", {})
	player.statuses = starting_statuses.duplicate(true)

	# --- 5) Apply flags ---
	var starting_flags: Dictionary = archetype.get("starting_flags", {})
	player.run_flags = starting_flags.duplicate(true)
	player.battle_flags = {} # starts empty

	# --- 6) Extract starting deck & oath ---
	var starting_deck: Array = archetype.get("starting_deck", [])
	result["starting_deck"] = starting_deck.duplicate(true)

	var starting_oath_id: String = str(archetype.get("starting_oath", ""))
	result["starting_oath_id"] = starting_oath_id

	# (Optional) Validate oath exists (non-fatal for MVP)
	if starting_oath_id != "" and not registry.has_oath(starting_oath_id):
		push_warning("PlayerFactory: starting oath not found in registry: %s" % starting_oath_id)

	# (Optional) Validate cards exist (non-fatal for MVP)
	for entry in starting_deck:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var card_id := str(entry.get("card_id", ""))
		if card_id != "" and not registry.has_card(card_id):
			push_warning("PlayerFactory: starting deck card not found: %s" % card_id)

	# --- 7) Return ---
	result["player"] = player
	return result
