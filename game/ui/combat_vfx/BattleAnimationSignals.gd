extends RefCounted

const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const BRONZE := Color("eeb66d")
const BLIGHT := Color("a6a66d")
const WOUND := Color("b05446")

var surface: Control
var strokes: Impacts
var hero_metrics: Control
var enemy_metrics: Control
var hero_effects: Control
var draw_slot: Control
var preview_values: Control

var drawn := 0
var energy := 0
var blight := 0
var _received_battle := 0
var _received_round := 0
var _contact: DungeonBattle.TurnResult

func _init(layer: Control) -> void:
	surface = layer
	strokes = Impacts.new(layer)

func receive(battle: DungeonBattle) -> bool:
	var battle_id := battle.get_instance_id()
	if battle_id == _received_battle and battle.round_number == _received_round:
		return false
	_received_battle = battle_id
	_received_round = battle.round_number
	drawn = int(battle.turn_start.get("bonus_drawn", 0))
	energy = maxi(0, int(battle.turn_start.get("energy_delta", 0)))
	return drawn > 0 or energy > 0

func confirm(result: DungeonBattle.TurnResult, specialized_blight: bool) -> void:
	_contact = result
	blight = maxi(0, result.corruption_gained - (result.enemy_action_corruption_gained if specialized_blight else 0))

func clear() -> void:
	_contact = null
	drawn = 0
	energy = 0
	blight = 0

func preview(active: bool, time: float) -> void:
	if active:
		strokes.energy_glint(_rect(preview_values), time, BRONZE)

func received(time: float) -> void:
	if drawn > 0:
		_ring(_rect(draw_slot), time, BRONZE)
	if energy > 0:
		_ring(_metric(hero_metrics, "status.hero_energy"), time, BRONZE)

func contact(time: float, enemy: Rect2) -> void:
	if _contact == null:
		return
	if blight > 0:
		_ring(_metric(hero_metrics, "hud.blight"), (time - 0.14) / 0.86, BLIGHT)
		_ring(_rect(draw_slot), time, BLIGHT)
	var inflicted := _contact.applied_intent_status
	if inflicted.is_empty() and _contact.preparation_events.any(func(event: Dictionary) -> bool:
		return event.kind == "used" and event.applied
	):
		inflicted = DungeonBattle.Statuses.FLESH_ROT
	if not inflicted.is_empty():
		_ring(_hero_effect("effect_f." + inflicted), time, BLIGHT)
	if _contact.preparation_events.any(func(event: Dictionary) -> bool: return event.kind in ["created", "refreshed"]):
		_ring(_metric(enemy_metrics, "effect_f.prep_label"), time, BRONZE)
	if _contact.card_effects.any(func(card: Dictionary) -> bool: return card.get("status_applied", false)):
		_ring(_metric(enemy_metrics, "effect_f.status_label"), time, BRONZE)
	if _contact.periodic_enemy_hp > 0:
		_ring(enemy, (time - 0.31) / 0.69, WOUND)
	if _contact.periodic_hero_hp > 0:
		_ring(_hero_effect("effect_f.flesh_rot"), (time - 0.31) / 0.69, WOUND)

func _ring(rect: Rect2, time: float, tint: Color) -> void:
	if rect.has_area():
		strokes.rim(rect, time, tint)

func _hero_effect(detail: String) -> Rect2:
	if is_instance_valid(hero_effects) and hero_effects.is_visible_in_tree():
		for row in hero_effects.get_children():
			var bounds := _metric(row, detail)
			if bounds.has_area():
				return bounds
	return Rect2()

func _metric(row: Control, detail: String) -> Rect2:
	if is_instance_valid(row) and row.is_visible_in_tree():
		for node in row.get_children():
			if node.get_meta(&"status_detail", "") != detail:
				continue
			return _rect(node.get_node_or_null("Content/Metric/Icon") as Control)
	return Rect2()

func _rect(control: Control) -> Rect2:
	return surface.get_global_transform().affine_inverse() * control.get_global_rect() 		if is_instance_valid(control) and control.is_visible_in_tree() else Rect2()
