extends Node

const RunScene := preload("res://game/RunScreen.tscn")
const IntroScreen := preload("res://game/ui/screens/IntroScreen.gd")
const DEMO_DIFFICULTY := "hardcore"

@export var intro_scene: PackedScene
@export var startup_layer: CanvasLayer

@export_group("Музичні переходи")
@export_range(0.0, 8.0, 0.1, "suffix:s") var startup_music_fade_seconds := 2.5
@export_range(0.0, 8.0, 0.1, "suffix:s") var dungeon_crossfade_seconds := 3.0

@onready var menu := $MainMenu
@onready var character_selection: CharacterSelection = $CharacterSelection
@onready var pause_menu := $PauseLayer/PauseMenu
@onready var pause_access := $PauseAccess
@onready var menu_click: AudioStreamPlayer = $MenuClick
@onready var menu_music: AudioStreamPlayer = $MenuMusic
@onready var intro_layer: CanvasLayer = $IntroLayer

var battle: RunScreen
var intro: IntroScreen
var battle_focus: WeakRef
var initial_locale := ""
var quitting := false
var last_menu_click_frame := -1
var menu_music_volume := 1.0
var menu_music_fade: Tween

func _enter_tree() -> void:
	var player: AudioStreamPlayer = $MenuMusic
	menu_music_volume = player.volume_linear
	if startup_music_fade_seconds > 0.0:
		player.volume_linear = 0.0

func _ready() -> void:
	get_viewport().gui_focus_changed.connect(remember_battle_focus)
	get_tree().node_added.connect(connect_button_click)
	for button in find_children("*", "BaseButton", true, false):
		connect_button_click(button)
	if startup_layer == null:
		start_menu_music()
	else:
		menu.hide()

func start_menu_music() -> void:
	menu_music.play()
	if startup_music_fade_seconds > 0.0:
		menu_music_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		menu_music_fade.tween_property(menu_music, "volume_linear", menu_music_volume, startup_music_fade_seconds)

func finish_studio_splash() -> void:
	startup_layer.queue_free()
	startup_layer = null
	menu.show_home()

func connect_button_click(node: Node) -> void:
	var button := node as BaseButton
	if button != null and is_ancestor_of(button) and not button.pressed.is_connected(play_menu_click):
		button.pressed.connect(play_menu_click)

func play_menu_click() -> void:
	var frame := Engine.get_process_frames()
	if quitting or last_menu_click_frame == frame:
		return
	last_menu_click_frame = frame
	menu_click.play()

func _input(event: InputEvent) -> void:
	if battle == null or intro != null or quitting:
		return
	var cancel := event.is_action_pressed("ui_cancel")
	if cancel and not pause_menu.visible and battle.cancel_map_confirmation():
		get_viewport().set_input_as_handled()
		return
	var pause := event.is_action_pressed("run_pause") or (cancel and not event is InputEventJoypadButton)
	if not pause and not (pause_menu.visible and cancel):
		return
	get_viewport().set_input_as_handled()
	if pause_menu.visible:
		if not pause_menu.transitioning:
			play_menu_click()
		pause_menu.go_back()
	else:
		open_pause()

func open_character_selection() -> void:
	if battle != null or intro != null or quitting or not menu.visible:
		return
	if not GameRoot.ready_to_play:
		menu.show_start_error()
		return
	menu.hide()
	character_selection.open()

func close_character_selection() -> void:
	if not character_selection.visible or character_selection.confirming:
		return
	character_selection.hide()
	menu.show_home()

func start_run(character_id: String) -> void:
	if battle != null or intro != null or quitting or not character_selection.visible:
		return
	if not character_selection.confirming or character_selection.selected_id != character_id:
		return
	show_intro(character_id)

func show_intro(character_id: String) -> void:
	if not GameRoot.ready_to_play or not Registry.is_character_available_in_demo(character_id) or intro_scene == null:
		show_run_start_error()
		return
	var screen := intro_scene.instantiate()
	intro = screen as IntroScreen
	if intro == null:
		screen.free()
		show_run_start_error()
		return
	intro.continue_requested.connect(complete_intro.bind(character_id), CONNECT_ONE_SHOT)
	menu.hide()
	character_selection.hide()
	pause_menu.hide()
	intro_layer.add_child(intro)

func complete_intro(character_id: String) -> void:
	if intro == null or quitting:
		return
	var next := prepare_battle(character_id)
	intro_layer.remove_child(intro)
	intro.queue_free()
	intro = null
	if next == null:
		show_run_start_error()
		return
	install_battle(next)

func show_run_start_error() -> void:
	if battle == null:
		character_selection.show_start_error()
	else:
		pause_menu.show()
		pause_menu.show_start_error()

func prepare_battle(character_id: String, tutorial := false) -> RunScreen:
	if not GameRoot.ready_to_play or not Registry.is_character_available_in_demo(character_id):
		return null
	var next := RunScene.instantiate() as RunScreen
	next.hide()
	if tutorial:
		next.run = TutorialRun.new()
	var seed_value := 0 if tutorial else randi()
	if not tutorial and OS.is_debug_build():
		var args := OS.get_cmdline_user_args()
		if "--maze" in args:
			next.run = DungeonRun.new(true, "maze")
			var seed_index := args.find("--maze-seed")
			if seed_index >= 0:
				var raw_seed := args[seed_index + 1] if seed_index + 1 < args.size() else ""
				if not raw_seed.is_valid_int() or str(raw_seed.to_int()) != raw_seed:
					push_warning("Лабіринт · некоректний аргумент --maze-seed")
					next.free()
					return null
				seed_value = raw_seed.to_int()
	next.run.record_history = OS.is_debug_build() and not tutorial
	add_child(next)
	if not next.start_new_run(DEMO_DIFFICULTY, seed_value, character_id):
		remove_child(next)
		next.queue_free()
		return null
	return next

func open_tutorial() -> void:
	if battle == null and intro == null and startup_layer == null and menu.visible and not quitting:
		if not launch_tutorial():
			menu.show_start_error()

func launch_tutorial() -> bool:
	var next := prepare_battle(CharacterCatalog.DEFAULT_ID, true)
	if next == null:
		return false
	install_battle(next)
	return true

func install_battle(next: RunScreen) -> void:
	remove_battle("restarted")
	battle = next
	battle.start_history()
	battle.main_menu_requested.connect(return_to_menu)
	battle.start_game_requested.connect(start_game_after_tutorial)
	battle.pause_slot_changed.connect(pause_access.bind_slot)
	menu.hide()
	close_pause_layer()
	battle.show()
	transition_to_dungeon_audio()
	battle.activate_audio()
	pause_access.bind_slot(battle.get_pause_slot())

func transition_to_dungeon_audio() -> void:
	cancel_menu_music_fade()
	if not menu_music.playing or dungeon_crossfade_seconds <= 0.0:
		menu_music.stop()
		return
	menu_music_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	menu_music_fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	menu_music_fade.tween_property(menu_music, "volume_linear", 0.0, dungeon_crossfade_seconds)
	menu_music_fade.tween_callback(menu_music.stop)
	battle.run_audio.fade_in_ambience(dungeon_crossfade_seconds)

func cancel_menu_music_fade() -> void:
	if menu_music_fade != null:
		menu_music_fade.kill()

func return_to_menu() -> void:
	if battle == null or quitting:
		return
	remove_battle("returned_to_menu")
	close_pause_layer()
	menu.show_home()
	cancel_menu_music_fade()
	menu_music.volume_linear = menu_music_volume
	menu_music.play()

func remove_battle(reason := "closed") -> void:
	pause_access.bind_slot(null)
	battle_focus = null
	if battle != null:
		battle.finish_history(reason)
		battle.stop_audio()
		remove_child(battle)
		battle.queue_free()
		battle = null

func start_game_after_tutorial() -> void:
	return_to_menu()
	open_character_selection()

func remember_battle_focus(receiving: Control) -> void:
	if battle != null and not pause_menu.visible and battle.is_ancestor_of(receiving):
		battle_focus = weakref(receiving)

func open_pause() -> void:
	if battle == null or intro != null or pause_menu.visible or quitting:
		return
	play_menu_click()
	var viewport := get_viewport()
	var focused := viewport.gui_get_focus_owner()
	if battle.maze_map.visible:
		battle_focus = null
	if focused != null:
		remember_battle_focus(focused)
	if viewport.gui_is_dragging():
		viewport.gui_cancel_drag()
	initial_locale = TranslationServer.get_locale()
	battle.prepare_for_pause()
	get_tree().paused = true
	if menu_music.playing:
		menu_music.stream_paused = true
	pause_access.visible = false
	pause_menu.open(battle.has_unfinished_run())

func resume_run() -> void:
	if battle == null or not pause_menu.visible or quitting:
		return
	battle.prepare_to_resume(initial_locale != TranslationServer.get_locale())
	close_pause_layer()
	pause_access.visible = true
	var previous := battle_focus.get_ref() as Control if battle_focus != null else null
	if not battle.restore_focus_after_pause(previous):
		pause_access.button.grab_focus()

func close_pause_layer() -> void:
	pause_menu.hide()
	get_tree().paused = false
	menu_music.stream_paused = false

func do_pause_transition(action: StringName) -> void:
	if not pause_menu.visible or battle == null or intro != null or quitting:
		return
	match action:
		&"restart":
			if battle.run is TutorialRun:
				if not launch_tutorial():
					pause_menu.show_start_error()
			else:
				show_intro(battle.run.archetype_id)
		&"return": return_to_menu()
		&"quit": quit_application()

func quit_from_main_menu() -> void:
	if battle == null and menu.visible:
		quit_application()

func quit_application() -> void:
	if quitting:
		return
	play_menu_click()
	quitting = true
	cancel_menu_music_fade()
	menu_music.stop()
	if battle != null:
		battle.finish_history("quit")
		battle.stop_audio()
	if menu_click.playing:
		await menu_click.finished
	get_tree().quit()
