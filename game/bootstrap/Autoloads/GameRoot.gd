extends Node
class_name GameRootService

func _ready() -> void:
	print("GameRoot: boot...")

	# 1) Load registry
	var ok := Registry.load_all()
	if not ok:
		push_error("GameRoot: Registry failed to load")
		return

	# 2) Create player from archetype
	var archetype_id := "oathbearer"

	if not Registry.has_player_archetype(archetype_id):
		push_error("GameRoot: Archetype not found: %s" % archetype_id)
		return

	var created := PlayerFactory.create_from_archetype(Registry, archetype_id)
	var player: PlayerState = created["player"]
	var starting_deck_def: Array = created["starting_deck"]
	var starting_oath_id: String = created["starting_oath_id"]

	print("GameRoot: Player created")
	print("  HP: %d/%d" % [player.hp, player.hp_max])
	print("  Energy per turn: %d" % player.energy_max)
	print("  Corruption: %d" % player.corruption)
	print("  Starting oath: %s" % starting_oath_id)

	# 3) Create deck
	var deck: DeckState = DeckFactory.create_starting_deck(
		Registry,
		starting_deck_def,
		true,   # shuffle
		false   # split corruption
	)

	print("GameRoot: Deck created")
	print("  Draw pile size: %d" % deck.draw_pile.size())
	print("  Total cards: %d" % deck.total_cards())

	# 4) Simple sanity checks
	if deck.total_cards() == 0:
		push_warning("GameRoot: Deck is empty!")
	if player.hp <= 0:
		push_warning("GameRoot: Player starts dead?")

	print("GameRoot: boot OK.")
