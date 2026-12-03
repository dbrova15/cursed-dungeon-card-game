extends Node

const BattleScene := preload("res://game/Main.tscn")
const Phase := DungeonRun.Phase

@onready var menu := $MainMenu
@onready var pause_menu := $PauseLayer/PauseMenu
@onready var pause_access := $PauseAccess

var battle: Node2D
var battle_focus: WeakRef
var initial_locale := ""
var quitting := false

func _ready() -> void:
	get_viewport().gui_focus_changed.connect(remember_battle_focus)

func _input(event: InputEvent) -> void:
	if battle == null or quitting or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if pause_menu.visible:
		pause_menu.go_back()
	else:
		open_pause()

func start_run() -> void:
	if battle != null or quitting or not GameRoot.ready_to_play:
		return
	var next := prepare_battle()
	if next == null:
		menu.show_start_error()
		return
	install_battle(next)

func prepare_battle() -> Node2D:
	var next := BattleScene.instantiate() as Node2D
	next.hide()
	add_child(next)
	if not next.start_new_run(GameRoot.preferences.difficulty_id, randi()):
		remove_child(next)
		next.queue_free()
		return null
	return next

func install_battle(next: Node2D) -> void:
	remove_battle()
	battle = next
	battle.main_menu_requested.connect(return_to_menu)
	menu.hide()
	close_pause_layer()
	battle.show()
	pause_access.bind_slot(battle.hud.pause_slot)

func return_to_menu() -> void:
	if battle == null or quitting:
		return
	remove_battle()
	close_pause_layer()
	menu.show_home()

func remove_battle() -> void:
	pause_access.bind_slot(null)
	battle_focus = null
	if battle != null:
		remove_child(battle)
		battle.queue_free()
		battle = null

func remember_battle_focus(receiving: Control) -> void:
	if battle != null and not pause_menu.visible and battle.is_ancestor_of(receiving):
		battle_focus = weakref(receiving)

func open_pause() -> void:
	if battle == null or pause_menu.visible or quitting:
		return
	var viewport := get_viewport()
	var focused := viewport.gui_get_focus_owner()
	if focused != null:
		remember_battle_focus(focused)
	if viewport.gui_is_dragging():
		viewport.gui_cancel_drag()
	initial_locale = TranslationServer.get_locale()
	battle.hud.set_pause_focus_blocked(true)
	get_tree().paused = true
	pause_access.visible = false
	pause_menu.open(battle.run.phase not in [Phase.WON, Phase.LOST])

func resume_run() -> void:
	if battle == null or not pause_menu.visible or quitting:
		return
	if initial_locale != TranslationServer.get_locale():
		battle.hud.relocalize_battle()
	battle.hud.set_pause_focus_blocked(false)
	close_pause_layer()
	pause_access.visible = true
	var previous := battle_focus.get_ref() as Control if battle_focus != null else null
	if is_instance_valid(previous) and previous.is_visible_in_tree() and previous.focus_mode != Control.FOCUS_NONE \
			and not (previous is BaseButton and previous.disabled):
		previous.grab_focus()
	elif battle.hud.decision_popup.visible:
		battle.hud.decision_popup.restore_default_focus()
	else:
		pause_access.button.grab_focus()

func close_pause_layer() -> void:
	pause_menu.hide()
	get_tree().paused = false

func do_pause_transition(action: StringName) -> void:
	if not pause_menu.visible or battle == null or quitting:
		return
	match action:
		&"restart":
			var next := prepare_battle()
			if next == null:
				pause_menu.show_start_error()
			else:
				install_battle(next)
		&"return": return_to_menu()
		&"quit": quit_application()

func quit_from_main_menu() -> void:
	if battle == null and menu.visible:
		quit_application()

func quit_application() -> void:
	if quitting:
		return
	quitting = true
	get_tree().quit()
