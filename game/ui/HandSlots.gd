extends Control

@export var places: Array[Control]

var hand_slots: Array[int] = []
var prepared_slots: Array[int] = []

func sync_slots(hand_count: int, prepared_count: int, keep_slots: bool) -> void:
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
	var place := mini(slot, places.size() - 1)
	var target := places[place].position
	if slot > place:
		var spacing := target - places[place - 1].position
		target += spacing * (slot - place)
	card.position = target - position
