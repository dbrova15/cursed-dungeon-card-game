extends Control

# Профілі Godot для вбудованого контролера Retroid, у яких фізична X надходить як JOY_BUTTON_Y.
const RETROID_LABEL_LAYOUT_GUIDS := [
	"526574726f696420506f636b65742043",
	"64633735616665613536653363336132",
]

@onready var hud := get_parent()
@onready var details: PanelContainer = $DetailsCenter/Details
@onready var description: Label = $DetailsCenter/Details/Insets/Description
@onready var inspect_hint: Label = $InspectHint

var hand_slot := -1
var using_gamepad := false

func _ready() -> void:
	BattleText.message(inspect_hint, "hud.inspect_hint")
	get_viewport().gui_focus_changed.connect(_on_focus_changed)

func before_render() -> void:
	details.hide()
	inspect_hint.hide()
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
		update_inspect_hint(focused)
		return true
	if hud.in_tutorial:
		return true
	var card := nearest_hand_card()
	if card != null:
		card.grab_focus()
		return true
	var fallback: Array[Node] = hud.actions.get_children()
	fallback.append(hud.ending_menu)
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

func _on_focus_changed(focused: Control) -> void:
	details.hide()
	update_inspect_hint(focused)
	if is_instance_valid(focused) and hud.is_ancestor_of(focused) \
			and not focused.focus_exited.is_connected(inspect_hint.hide):
		focused.focus_exited.connect(inspect_hint.hide, CONNECT_ONE_SHOT)

func _input(event: InputEvent) -> void:
	var gamepad_input: bool = (event is InputEventJoypadButton and event.pressed) \
		or (event is InputEventJoypadMotion and absf(event.axis_value) >= 0.5)
	var desktop_input: bool = ((event is InputEventKey or event is InputEventMouseButton) and event.pressed) \
		or (event is InputEventMouseMotion and event.relative.length_squared() > 0.0)
	if (gamepad_input or desktop_input) and using_gamepad != gamepad_input:
		using_gamepad = gamepad_input
		update_inspect_hint(get_viewport().gui_get_focus_owner())

func update_inspect_hint(focused: Control) -> void:
	inspect_hint.visible = using_gamepad and is_available(focused) and hud.is_ancestor_of(focused) \
		and not description_for(focused).is_empty()

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not inspect_pressed(event):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not is_available(focused) or not hud.is_ancestor_of(focused):
		return
	if not toggle_details(focused):
		return
	get_viewport().set_input_as_handled()

func inspect_pressed(event: InputEvent) -> bool:
	if OS.has_feature("android") and event is InputEventJoypadButton \
			and Input.get_joy_guid(event.device) in RETROID_LABEL_LAYOUT_GUIDS:
		return event.is_pressed() and event.button_index == JOY_BUTTON_Y
	return event.is_action_pressed("inspect_control")

func toggle_details(control: Control) -> bool:
	var content := description_for(control)
	if content.is_empty():
		return false
	BattleText.bind(description, &"text", BattleText.source_for(control, &"tooltip_text") if not control.tooltip_text.is_empty() else func(): return content)
	details.visible = not details.visible
	return true

func description_for(control: Control) -> String:
	if not control.tooltip_text.is_empty():
		return control.tooltip_text
	if not control.accessibility_description.is_empty():
		return control.accessibility_name + "\n" + control.accessibility_description
	return ""
