extends Control

@export var places: Array[Control]
@export_range(0.0, 20.0) var expanded_gap := 5.0
@export_range(0.0, 160.0) var expanded_left_margin := 0.0
@export_range(0.0, 160.0) var expanded_right_margin := 0.0

var hand_slots: Array[int] = []
var prepared_slots: Array[int] = []
var slot_count := 0

func sync_slots(hand_count: int, prepared_count: int, keep_slots: bool) -> void:
	slot_count = hand_count + prepared_count
	for place in places:
		place.visible = slot_count <= places.size()
	if keep_slots and hand_slots.size() == hand_count and prepared_slots.size() == prepared_count:
		return
	hand_slots.assign(range(hand_count))
	prepared_slots.assign(range(hand_count, hand_count + prepared_count))

func play_card(index: int) -> void:
	prepared_slots.append(hand_slots.pop_at(index))

func return_card(index: int) -> void:
	hand_slots.append(prepared_slots.pop_at(index))

func place_card(card: Control, index: int) -> void:
	var slot := hand_slots[index]
	if slot_count > places.size():
		var expanded_width := size.x + expanded_left_margin + expanded_right_margin
		var gap_width := expanded_gap * (slot_count - 1)
		var width := minf(places[0].size.x, (expanded_width - gap_width) / slot_count)
		var scale_factor := width / places[0].size.x
		var left := (expanded_width - width * slot_count - gap_width) * 0.5 - expanded_left_margin
		card.scale = Vector2.ONE * scale_factor
		card.position = Vector2(left + slot * (width + expanded_gap), size.y * (1.0 - scale_factor))
		return
	var target := places[slot].position
	card.scale = Vector2.ONE
	card.position = target - position
