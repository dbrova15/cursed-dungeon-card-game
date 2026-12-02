extends RefCounted
class_name DeckFactory

## Creates a DeckState from starting deck definition:
## [
##   { "card_id": "strike", "count": 5 },
##   { "card_id": "defend", "count": 5 }
## ]
##
## Options:
## - shuffle: bool (default true)
## - split_corruption: bool (default false) -> if true, moves cards with tag/type "corruption" to corruption_pile
static func create_starting_deck(registry: RegistryService, starting_deck_def: Array, shuffle: bool = true, split_corruption: bool = false) -> DeckState:
	var deck := DeckState.new()

	# 1) Expand {card_id,count} into flat list of card IDs
	var expanded: Array[String] = []

	for entry in starting_deck_def:
		if typeof(entry) != TYPE_DICTIONARY:
			push_warning("DeckFactory: invalid deck entry (not a Dictionary): %s" % str(entry))
			continue

		var card_id := str(entry.get("card_id", ""))
		var count := int(entry.get("count", 1))

		if card_id == "":
			push_warning("DeckFactory: missing card_id in entry: %s" % str(entry))
			continue

		if count <= 0:
			push_warning("DeckFactory: non-positive count for %s: %d" % [card_id, count])
			continue

		if not registry.has_card(card_id):
			push_warning("DeckFactory: card not found in registry: %s" % card_id)
			continue

		for i in range(count):
			expanded.append(card_id)

	# 2) Optionally split corruption cards
	if split_corruption:
		for card_id in expanded:
			var card_def: Dictionary = registry.get_card(card_id)
			if _is_corruption_card(card_def):
				deck.corruption_pile.append(card_id)
			else:
				deck.draw_pile.append(card_id)
	else:
		deck.draw_pile = expanded

	# 3) Shuffle draw pile
	if shuffle:
		deck.draw_pile.shuffle()

	return deck


# -------------------------
# Helpers
# -------------------------

static func _is_corruption_card(card_def: Dictionary) -> bool:
	# MVP heuristic:
	# - type == "corruption"
	# - OR tags contains "corruption"
	var t := str(card_def.get("card_type", card_def.get("type", "")))
	if t.to_lower() == "corruption":
		return true

	var tags = card_def.get("tags", [])
	if typeof(tags) == TYPE_ARRAY:
		for tag in tags:
			if str(tag).to_lower() == "corruption":
				return true

	return false
