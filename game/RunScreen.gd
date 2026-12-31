class_name RunScreen
extends Node2D

signal main_menu_requested
signal start_game_requested
signal pause_slot_changed(slot: Control)

const PlaytestRunLog := preload("res://game/run/PlaytestRunLog.gd")
const DungeonMapData := preload("res://game/ui/DungeonMapData.gd")
const RoomRevealView := preload("res://game/ui/RoomReveal.gd")

var run := DungeonRun.new(true)
var displayed_roll := -1
var introduced_roll := -1
var resolving := false
var _history: PlaytestRunLog
@onready var hud := $Interface/HUD
@onready var maze_map := $MapInterface/DungeonMapScene
@onready var room_reveal := $Interface/RoomReveal as RoomRevealView
@onready var reveal_pause_slot: Control = room_reveal.pause_slot
@onready var run_audio := $Audio
@onready var enemy_intro := $Interface/EnemyIntroPopup
@onready var battle_prompt := $TutorialPrompts/BattlePrompt

func _ready() -> void:
	maze_map.enemy_portrait = hud.enemy_portrait
	room_reveal.result_confirmed.connect(_confirm_tutorial_room_result)
	run.choice_effects_applied.connect(run_audio.play_choice_effects)
	var rewards = hud.decision_popup.rewards
	rewards.faces_shown.connect(run_audio.fade_battle_victory.bind(rewards.flip_half_seconds))
	refresh()

func start_new_run(difficulty_id: String, seed_value: int, character_id := CharacterCatalog.DEFAULT_ID) -> bool:
	if run.phase != DungeonRun.Phase.START or not run.start(seed_value, difficulty_id, character_id):
		return false
	if run.maze != null:
		hud.maze_side_slots.apply()
		$Board.set_result_slot(hud.maze_side_slots.die_result)
	if run is TutorialRun:
		maze_map.tutorial_lessons = run.lessons
	refresh()
	return true

func start_history() -> void:
	if not run.record_history:
		return
	_history = PlaytestRunLog.new()
	var error := _history.start(run)
	if error != OK:
		push_warning("Не вдалося відкрити історію забігу · " + error_string(error))
		run.record_history = false
		run.metrics_trace.clear()
		_history = null
		return
	run.history_committed.connect(capture_history)

func capture_history() -> void:
	_history.capture(run)

func finish_history(reason: String) -> void:
	if _history != null:
		_history.finish(run, reason)

func _exit_tree() -> void:
	finish_history("closed")

func activate_audio() -> void:
	$Board.sound_enabled = true
	room_reveal.board.sound_enabled = true
	run_audio.activate(run)
	if introduced_roll < 0:
		refresh()

func stop_audio() -> void:
	$Board.cancel_roll()
	room_reveal.cancel()
	run_audio.deactivate()
	for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		player.stop()

func get_pause_slot() -> Control:
	if maze_map.visible:
		return maze_map.pause_slot
	if room_reveal.visible:
		return reveal_pause_slot
	return hud.pause_slot

func has_unfinished_run() -> bool:
	return run.phase not in [DungeonRun.Phase.WON, DungeonRun.Phase.LOST] \
		and not (run is TutorialRun and run.is_complete())

func prepare_for_pause() -> void:
	if _history != null:
		_history.set_paused(true)
	$Board.set_sound_paused(true)
	room_reveal.board.set_sound_paused(true)
	hud.set_pause_focus_blocked(true)
	maze_map.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED

func prepare_to_resume(locale_changed: bool) -> void:
	if _history != null:
		_history.set_paused(false)
	$Board.set_sound_paused(false)
	room_reveal.board.set_sound_paused(false)
	if locale_changed:
		hud.relocalize_battle()
	hud.set_pause_focus_blocked(false)
	maze_map.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED

func restore_focus_after_pause(previous: Control) -> bool:
	if enemy_intro.visible and not run is TutorialRun:
		enemy_intro.reset_focus()
		return true
	if is_instance_valid(previous) and previous.is_visible_in_tree() and previous.focus_mode != Control.FOCUS_NONE \
			and not (previous is BaseButton and previous.disabled):
		previous.grab_focus()
		return true
	if run is TutorialRun and (enemy_intro.visible or battle_prompt.visible or hud.demo_ending.visible):
		return true
	if maze_map.visible:
		return true
	if room_reveal.visible:
		return room_reveal.result_panel.visible
	if hud.decision_popup.visible:
		hud.decision_popup.restore_default_focus()
		return true
	return hud.navigation.restore_focus()

func cancel_map_confirmation() -> bool:
	return maze_map.visible and maze_map.cancel_entry()

func _unhandled_input(event: InputEvent) -> void:
	if run is TutorialRun and get_viewport().gui_get_focus_owner() == null and not get_tree().paused:
		if focus_tutorial_on_navigation(event):
			get_viewport().set_input_as_handled()
			return
	if run.phase == DungeonRun.Phase.ESCAPE and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_action("cancel", null, run.revision)

func focus_tutorial_on_navigation(event: InputEvent) -> bool:
	if not ["ui_left", "ui_right", "ui_up", "ui_down"].any(func(action: String) -> bool:
		return event.is_action_pressed(action, true)):
		return false
	var target: Control
	if enemy_intro.visible:
		target = enemy_intro.continue_button
	elif battle_prompt.visible:
		target = battle_prompt.continue_button
	elif room_reveal.result_panel.is_visible_in_tree():
		target = room_reveal.result_continue
	elif hud.demo_ending.is_visible_in_tree():
		target = hud.ending_start if hud.ending_start.visible else hud.ending_menu
	elif hud.decision_popup.visible:
		target = hud.decision_popup.default_focus
	elif run.phase in [DungeonRun.Phase.PLAY, DungeonRun.Phase.MULLIGAN]:
		target = hud.navigation.nearest_hand_card()
	if target == null:
		return false
	target.grab_focus()
	return true

func _on_action(key: String, value: Variant, version: int) -> void:
	if get_tree().paused or enemy_intro.visible or battle_prompt.visible or resolving or version != run.revision:
		return
	if key == "card" and value is int and hud.deck_motion.is_returning(value):
		return
	var leaves_planning := key == "end" or (key == "escape" and run.can_escape())
	if run.phase == DungeonRun.Phase.PLAY and leaves_planning and not hud.deck_motion.active_returns.is_empty():
		resolving = true
		await hud.deck_motion.returns_finished
		resolving = false
	var can_return_to_menu: bool = run.phase in [DungeonRun.Phase.WON, DungeonRun.Phase.LOST] \
		or (run is TutorialRun and run.is_complete())
	if key == "main_menu" and can_return_to_menu:
		main_menu_requested.emit()
		return
	if key == "tutorial_start_game" and run is TutorialRun and run.is_complete():
		start_game_requested.emit()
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
		var applies_reward := key == "reward" or (key == "target" and run.selection_origin == DungeonRun.Phase.REWARD)
		var reward_without_reveal: bool = applies_reward and not hud.decision_popup.rewards.has_revealed_reward()
		var reads_diary: bool = run_audio.reads_diary(run, key, value)
		var is_choice := run.phase in [DungeonRun.Phase.EVENT, DungeonRun.Phase.REWARD, DungeonRun.Phase.TARGET]
		var hp_before := run.hero.hp if is_choice else -1
		var corruption_before := run.corruption_added_outside_battle
		if not run.command(key, value, version):
			return
		run_audio.play_choice_result(run, reads_diary, hp_before >= 0 and run.hero.hp > hp_before, corruption_before)
		if key == "card":
			hud.hand_card_played(value)
		if reward_without_reveal and run.phase != DungeonRun.Phase.TARGET:
			hud.decision_popup.play_reward_claim()
	refresh()

func _on_room_landed(token: int) -> void:
	if run.phase != DungeonRun.Phase.ROOM_REVEAL or token != run.roll_id or enemy_intro.visible:
		return
	room_reveal.board.finish_external(token)
	if run is TutorialRun:
		var revisiting := run.maze.is_revisiting()
		var room_kind: String = run.maze.room().kind
		if revisiting or room_kind == "enemy":
			var repeated: bool = run.lessons.seen(TutorialRun.Lessons.ENEMY_RESULT)
			var key := "tutorial.die_revisit" if revisiting else (
				"tutorial.die_enemy_again" if repeated else "tutorial.die_enemy")
			room_reveal.present_result(run.maze.reveal_face(), token, revisiting, key)
			return
	if run.maze.is_revisiting() and run.current_room().is_empty():
		enemy_intro.present_unchanged_room()
		hud.set_battle_modal_open(true)
		return
	if run.finish_room_roll(token):
		refresh()

func _confirm_tutorial_room_result(token: int) -> void:
	if get_tree().paused or not run is TutorialRun or not room_reveal.result_panel.visible:
		return
	var revisiting := run.maze.is_revisiting()
	if not run.finish_room_roll(token):
		return
	if not revisiting:
		run.lessons.mark(TutorialRun.Lessons.ENEMY_RESULT)
	room_reveal.dismiss_result()
	refresh()

func _on_landed(token: int) -> void:
	if run.phase != DungeonRun.Phase.ROLL_INTENT or token != run.roll_id or enemy_intro.visible or battle_prompt.visible:
		return
	$Board.finish_external(token)
	var first := run.battle.deck.hand.size()
	var available := run.battle.deck.draw_pile.size()
	run.finish_roll(token)
	resolving = true
	refresh()
	await hud.deal_hand(first, available)
	resolving = false
	if run is TutorialRun:
		if not present_tutorial_intent():
			refresh()
	else:
		hud.navigation.restore_focus()

func present_tutorial_intent() -> bool:
	if not run is TutorialRun or not run.is_guard_lesson() or run.battle.round_number not in [1, 2]:
		return false
	var first := run.battle.round_number == 1
	if first and not run.lessons.seen(TutorialRun.Lessons.TURN_STAGES):
		battle_prompt.present_turn_stages(TutorialRun.Lessons.TURN_STAGES)
		block_for_battle_prompt()
		return true
	var lesson := TutorialRun.Lessons.FIRST_INTENT if first else TutorialRun.Lessons.SECOND_INTENT
	if run.lessons.seen(lesson):
		return false
	var arguments := {
		"face": run.face,
		"intent": ContentText.intent.bind(run.battle.enemy.id, run.battle.intent_slot),
	}
	if first:
		battle_prompt.present_intent_example(lesson, run.battle, hud.intent_art_id(run.battle),
			"tutorial.combat_first_result", arguments)
	else:
		battle_prompt.present(lesson, "tutorial.combat_second_result", arguments, true)
	block_for_battle_prompt()
	return true

func block_for_battle_prompt() -> void:
	hud.set_battle_modal_open(true)
	var targets: Array[Control] = []
	if battle_prompt.show_intent:
		targets.assign([hud.intent_card, hud.maze_side_slots.die_result.get_node("LessonFocus")])
	if not battle_prompt.target_card.is_empty():
		var index := run.battle.deck.hand.find(battle_prompt.target_card)
		if index >= 0 and index < hud.hand.get_child_count():
			targets.append(hud.hand.get_child(index))
	if not targets.is_empty():
		hud.tutorial_spotlight.present(battle_prompt.current, targets, null, true)
		hud.tutorial_spotlight.set_hint_visible(true)

func _on_battle_prompt_confirmed(lesson: StringName) -> void:
	if run is TutorialRun and not get_tree().paused:
		run.lessons.mark(lesson)
		if lesson == TutorialRun.Lessons.TURN_STAGES and present_tutorial_intent():
			return
		refresh()

func _on_intro_completed() -> void:
	if enemy_intro.unchanged_room and run.phase == DungeonRun.Phase.ROOM_REVEAL:
		run.finish_room_roll(displayed_roll)
	if run is TutorialRun and enemy_intro.show_tutorial_hint:
		run.lessons.mark(TutorialRun.Lessons.COMBAT_INTRO)
	refresh()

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
	if run is TutorialRun:
		refresh()
	else:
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
	var priest_transformed := false
	var intent_art: String = hud.intent_art_id(finished_battle)
	hud.show_exchange(run, run_audio.has_sword_swing(finished_battle, intent_art),
		run_audio.approach_cues(finished_battle))
	await hud.arena.contact
	if run.command("end", null, version):
		var result := finished_battle.turn_history.back() as DungeonBattle.TurnResult
		priest_transformed = result.seal_broken and finished_battle.enemy.id == "enemy_bone_priest"
		run_audio.play_exchange(result, intent_art, finished_battle.enemy.id)
		run_audio.play_battle_victory(run)
	var discard: Tween = hud.discard_hand()
	if run.battle == finished_battle:
		hud.display_battle(run)
	else:
		hud.update_hero(run)
	hud.show_turn_result(run, finished_battle)
	await hud.arena.settled
	if discard and discard.is_running():
		await discard.finished
	await run_audio.wait_for_battle_victory(run)
	resolving = false
	if priest_transformed and run.phase == DungeonRun.Phase.ROLL_INTENT:
		enemy_intro.present_priest_transition(hud.enemy_portrait(finished_battle.enemy.id))
	refresh()

func _on_visibility_changed() -> void:
	if not is_node_ready():
		return
	if is_visible_in_tree():
		refresh()
	else:
		$MapInterface.hide()
		$Interface.hide()
		$Board/Distance.hide()
		$Interface/HUD/HearthBackdrop.hide()
		$Interface/HUD/TutorialLayer.hide()

func refresh() -> void:
	if not is_visible_in_tree():
		return
	run_audio.present(run)
	var exploring := run.maze != null and run.phase == DungeonRun.Phase.EXPLORATION
	var revealing := run.phase == DungeonRun.Phase.ROOM_REVEAL
	switch_presentation(exploring, revealing)
	if exploring:
		return
	if revealing:
		if displayed_roll != run.roll_id:
			displayed_roll = run.roll_id
			room_reveal.roll(run.maze.reveal_face(), run.roll_id, run.maze.is_revisiting(), run is TutorialRun)
		return
	var tutorial := run is TutorialRun
	if tutorial and not resolving and not battle_prompt.visible and run.battle != null:
		battle_prompt.offer_symbols(run, hud.intent_art_id(run.battle))
	var defer_coaching: bool = tutorial and (resolving or battle_prompt.visible)
	hud.render(run, false, defer_coaching)
	if battle_prompt.visible:
		block_for_battle_prompt()
		return
	var pending_roll := run.phase == DungeonRun.Phase.ROLL_INTENT and displayed_roll != run.roll_id
	if pending_roll and run.battle.round_number == 0 and introduced_roll != run.roll_id:
		var auto_dismiss := introduced_roll >= 0 and not tutorial
		introduced_roll = run.roll_id
		var enemy_id: String = run.battle.enemy.id
		var arrived_on_revisit: bool = run.maze != null and run.maze.is_revisiting() and run.maze.interaction().attempt == 1
		var hint: bool = tutorial and run.is_guard_lesson() and not run.lessons.seen(TutorialRun.Lessons.COMBAT_INTRO)
		enemy_intro.compact_layout = tutorial
		enemy_intro.present(enemy_id, hud.enemy_portrait(enemy_id), auto_dismiss and not arrived_on_revisit,
			hint, arrived_on_revisit, not tutorial)
	if enemy_intro.visible:
		hud.set_battle_modal_open(true)
		return
	if pending_roll and run is TutorialRun and run.is_guard_lesson() and run.battle.round_number == 1 \
		and not run.lessons.seen(TutorialRun.Lessons.COMBAT_REPEAT):
		battle_prompt.present(TutorialRun.Lessons.COMBAT_REPEAT, "tutorial.combat_repeat")
		block_for_battle_prompt()
		return
	if not resolving:
		hud.navigation.restore_focus()
	if pending_roll:
		displayed_roll = run.roll_id
		$Board.roll(run.face,run.roll_id)

func switch_presentation(exploring: bool, revealing: bool) -> void:
	var previous_slot := get_pause_slot()
	var battle_hud := not exploring and not revealing
	$Board.visible = battle_hud
	$Board/Distance.visible = battle_hud
	$Interface.visible = not exploring
	$MapInterface.visible = exploring
	$Interface/HUD/HearthBackdrop.visible = battle_hud
	$Interface/HUD/TutorialLayer.visible = battle_hud
	hud.visible = battle_hud
	room_reveal.visible = revealing
	if exploring:
		maze_map.present(DungeonMapData.from_run(run), run.revision)
	else:
		maze_map.deactivate()
	var next_slot := get_pause_slot()
	if next_slot != previous_slot:
		pause_slot_changed.emit(next_slot)
