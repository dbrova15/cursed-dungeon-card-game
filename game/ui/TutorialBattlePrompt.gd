extends Control

signal confirmed(lesson: StringName)

const PopupTextFit := preload("res://game/ui/PopupTextFit.gd")

@onready var continue_button: Button = %Continue

var current := &""
var show_intent := false
var target_card := ""

func present(lesson: StringName, key: String, arguments := {}, highlight_intent := false, card_id := "") -> void:
	current = lesson
	show_intent = highlight_intent
	target_card = card_id
	%CardLesson.hide()
	%Heading.hide()
	%Explanation.show()
	if key.is_empty():
		BattleText.clear(%Explanation)
	else:
		BattleText.bind(%Explanation, &"text", localized_explanation.bind(key, arguments))
	fit_explanation()
	BattleText.message(continue_button, "tutorial.next")
	show()

func present_turn_stages(lesson: StringName) -> void:
	present(lesson, "tutorial.turn_stages")
	BattleText.message(%Heading, "tutorial.turn_stages_title")
	%Heading.show()

func offer_symbols(run: TutorialRun, intent_art_id: String) -> bool:
	if run.battle == null or run.phase not in [DungeonRun.Phase.PLAY, DungeonRun.Phase.MULLIGAN]:
		return false
	var lessons := run.lessons
	if run.is_guard_lesson():
		if run.battle.round_number == 1 and lessons.seen(lessons.FIRST_INTENT):
			if not lessons.seen(lessons.DEFEND_SYMBOL):
				present_player_example(lessons.DEFEND_SYMBOL, "defend")
				return true
			if not lessons.seen(lessons.STRIKE_SYMBOL):
				present_player_example(lessons.STRIKE_SYMBOL, "strike", "tutorial.symbol_strike")
				return true
			if run.battle.round_number == 2 and lessons.seen(lessons.SECOND_INTENT):
				if not lessons.seen(lessons.STANCE_SYMBOL):
					present_intent_example(lessons.STANCE_SYMBOL, run.battle, intent_art_id)
					return true
				if not lessons.seen(lessons.VOW_SYMBOL):
					present_player_example(lessons.VOW_SYMBOL, "vow")
					return true
		return false
	if run.battle.round_number == 1:
		if not lessons.seen(lessons.WAVE_SYMBOL):
			present_intent_example(lessons.WAVE_SYMBOL, run.battle, intent_art_id)
			return true
		if not lessons.seen(lessons.LUNGE_SYMBOL) and "lunge" in run.battle.deck.hand:
			present_player_example(lessons.LUNGE_SYMBOL, "lunge")
			return true
	elif run.battle.round_number == 2 and not lessons.seen(lessons.WAVE_OUTCOME):
		var result: DungeonBattle.TurnResult = run.battle.turn_history[0]
		var key := "tutorial.wave_applied" if result.enemy_action_corruption_gained > 0 else "tutorial.wave_blocked"
		var hand_key := "tutorial.wave_in_hand" if RunChoices.CORRUPTION in run.battle.deck.hand else "tutorial.wave_not_in_hand"
		present(lessons.WAVE_OUTCOME, key, {"count": result.enemy_action_corruption_gained})
		BattleText.bind(%Explanation, &"text", BattleText.join.bind(BattleText.source_for(%Explanation),
			Localization.text.bind(hand_key), " "))
		fit_explanation()
		return true
	return false

func present_player_example(lesson: StringName, card_id: String, key := "") -> void:
	present(lesson, key, {}, false, card_id)
	%Explanation.visible = not key.is_empty()
	%CardLesson.show()
	%CardLesson.present_player(lesson, card_id)

func present_intent_example(lesson: StringName, battle: DungeonBattle, art_id: String,
		key := "", arguments := {}) -> void:
	present(lesson, key, arguments, true)
	%Explanation.visible = not key.is_empty()
	%CardLesson.show()
	%CardLesson.present_intent(lesson, battle, art_id)

func localized_explanation(key: String, arguments: Dictionary) -> String:
	var localized := arguments.duplicate()
	for name in localized:
		if localized[name] is Callable:
			localized[name] = localized[name].call()
	return Localization.text(key, localized)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		BattleText.refresh_tree(self)
		fit_explanation()

func fit_explanation() -> void:
	PopupTextFit.fit(%Explanation, %Explanation.custom_maximum_size.x)

func _on_continue_pressed() -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	hide()
	confirmed.emit(current)
