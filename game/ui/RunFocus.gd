extends Control

@onready var hud := get_parent()
@onready var details: PanelContainer = $Details
@onready var description: Label = $Details/Insets/Description

var hand_slot := -1

func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus_changed)

func before_render() -> void:
	details.hide()
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and focused.get_parent() == hud.hand:
		hand_slot = focused.get_index()
	else:
		hand_slot = -1

func restore_focus() -> bool:
	if not is_visible_in_tree() or get_tree().paused or hud.decision_popup.visible:
		return false
	var focused := get_viewport().gui_get_focus_owner()
	if is_available(focused) and hud.is_ancestor_of(focused):
		return true
	var card := nearest_hand_card()
	if card != null:
		card.grab_focus()
		return true
	var fallback: Array[Node] = hud.actions.get_children()
	if hud.choice_panel.visible:
		fallback = hud.choice_panel.choices.get_children()
	fallback.append(hud.battle_actions.end_turn_button)
	for candidate in fallback:
		if is_available(candidate):
			candidate.grab_focus()
			return true
	return false

func nearest_hand_card() -> Button:
	var best: Button
	var best_distance: int = hud.hand.get_child_count() + 1
	for card in hud.hand.get_children():
		var distance := absi(card.get_index() - hand_slot)
		if distance < best_distance and is_available(card):
			best = card
			best_distance = distance
	return best

func is_available(control: Control) -> bool:
	return is_instance_valid(control) and control.is_visible_in_tree() \
		and control.get_focus_mode_with_override() != Control.FOCUS_NONE \
		and not (control is BaseButton and control.disabled)

func _on_focus_changed(_focused: Control) -> void:
	details.hide()

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed("inspect_control"):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not is_available(focused) or not hud.is_ancestor_of(focused):
		return
	var content := focused.tooltip_text
	if content.is_empty() and not focused.accessibility_description.is_empty():
		content = focused.accessibility_name + "\n" + focused.accessibility_description
	if content.is_empty():
		return
	description.text = content
	details.visible = not details.visible
	get_viewport().set_input_as_handled()
