class_name RunScreen
extends Node2D

signal main_menu_requested

var run := DungeonRun.new()
var displayed_roll := -1
var resolving := false
@onready var hud := $Interface/HUD

func _ready() -> void:
	refresh()

func start_new_run(difficulty_id: String, seed_value: int) -> bool:
	if run.phase != DungeonRun.Phase.START or not run.start(seed_value, difficulty_id):
		return false
	refresh()
	return true

func get_pause_slot() -> Control:
	return hud.pause_slot

func has_unfinished_run() -> bool:
	return run.phase not in [DungeonRun.Phase.WON, DungeonRun.Phase.LOST]

func prepare_for_pause() -> void:
	hud.set_pause_focus_blocked(true)

func prepare_to_resume(locale_changed: bool) -> void:
	if locale_changed:
		hud.relocalize_battle()
	hud.set_pause_focus_blocked(false)

func restore_focus_after_pause(previous: Control) -> bool:
	if is_instance_valid(previous) and previous.is_visible_in_tree() and previous.focus_mode != Control.FOCUS_NONE \
			and not (previous is BaseButton and previous.disabled):
		previous.grab_focus()
		return true
	if hud.decision_popup.visible:
		hud.decision_popup.restore_default_focus()
		return true
	return hud.navigation.restore_focus()

func _unhandled_input(event: InputEvent) -> void:
	if run.phase == DungeonRun.Phase.ESCAPE and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_action("cancel", null, run.revision)

func _on_action(key: String, value: Variant, version: int) -> void:
	if get_tree().paused or resolving or version != run.revision:
		return
	if key == "card" and value is int and hud.deck_motion.is_returning(value):
		return
	var leaves_planning := key == "end" or (key == "escape" and run.can_escape())
	if run.phase == DungeonRun.Phase.PLAY and leaves_planning and not hud.deck_motion.active_returns.is_empty():
		resolving = true
		await hud.deck_motion.returns_finished
		resolving = false
	if key == "main_menu" and run.phase in [DungeonRun.Phase.WON, DungeonRun.Phase.LOST]:
		main_menu_requested.emit()
		return
	if key == "end" and run.phase == DungeonRun.Phase.PLAY:
		await finish_exchange(version)
		return
	elif key == "keep" and run.phase == DungeonRun.Phase.MULLIGAN and value is Array:
		await replace_hand(value, version)
		return
	elif key == "undo" and run.phase == DungeonRun.Phase.PLAY and value is int:
		return_card(value, version)
		return
	else:
		run.command(key,value,version)
		if run.revision == version:
			return
		if key == "card":
			hud.hand_card_played(value)
	refresh()

func _on_landed(token: int) -> void:
	if token != run.roll_id:
		return
	if run.phase != DungeonRun.Phase.ROLL_INTENT:
		return
	var first := run.battle.deck.hand.size()
	var available := run.battle.deck.draw_pile.size()
	run.finish_roll(token)
	resolving = true
	refresh()
	await hud.deal_hand(first, available)
	resolving = false
	hud.navigation.restore_focus()

func replace_hand(indices: Array, version: int) -> void:
	var kept := run.battle.deck.hand.size() - indices.size()
	var available := run.battle.deck.draw_pile.size()
	run.command("keep", indices, version)
	if run.revision == version:
		return
	resolving = true
	var discard: Tween = hud.discard_hand(indices)
	if discard:
		await discard.finished
	refresh()
	await hud.deal_hand(kept, available)
	resolving = false
	hud.navigation.restore_focus()

func return_card(index: int, version: int) -> void:
	run.command("undo", index, version)
	if run.revision == version:
		return
	hud.return_to_hand(index, run)
	hud.navigation.restore_focus()

func finish_exchange(version: int) -> void:
	resolving = true
	var finished_battle := run.battle
	hud.show_exchange(run)
	await hud.arena.contact
	run.command("end", null, version)
	var discard: Tween = hud.discard_hand()
	if run.battle == finished_battle:
		hud.display_battle(run)
	hud.update_vitality(run.hero.hp, run.hero.hp_max)
	hud.update_blight(run.cards.count("corruption"))
	hud.show_turn_result(run, finished_battle)
	await hud.arena.settled
	if discard and discard.is_running():
		await discard.finished
	resolving = false
	refresh()

func refresh() -> void:
	hud.render(run)
	if not resolving:
		hud.navigation.restore_focus()
	if run.phase == DungeonRun.Phase.ROLL_INTENT and displayed_roll != run.roll_id:
		displayed_roll = run.roll_id
		$Board.roll(run.face,run.roll_id)
