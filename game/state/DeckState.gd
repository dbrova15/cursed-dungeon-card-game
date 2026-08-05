extends Resource
class_name DeckState

# Player piles
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
var hand: Array[String] = []

# Optional: separate corruption pile (if you use it as a dedicated pool)
var corruption_pile: Array[String] = []

func reset() -> void:
	draw_pile.clear()
	discard_pile.clear()
	hand.clear()
	corruption_pile.clear()

func total_cards() -> int:
	return draw_pile.size() + discard_pile.size() + hand.size() + corruption_pile.size()
