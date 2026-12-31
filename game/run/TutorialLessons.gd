extends RefCounted

const ROOM_INTRO := &"room_intro"
const REVISIT_INTRO := &"revisit_intro"
const ENEMY_RESULT := &"enemy_result"
const OFFERING := &"bone_altar_offering"
const DIARY := &"forgotten_diary"
const FIRST_REWARD := &"first_reward"
const COMBAT_INTRO := &"combat_intro"
const COMBAT_REPEAT := &"combat_repeat"
const TURN_STAGES := &"turn_stages"
const FIRST_INTENT := &"first_intent"
const SECOND_INTENT := &"second_intent"
const DEFEND_SYMBOL := &"defend_symbol"
const STRIKE_SYMBOL := &"strike_symbol"
const STANCE_SYMBOL := &"stance_symbol"
const VOW_SYMBOL := &"vow_symbol"
const WAVE_SYMBOL := &"wave_symbol"
const LUNGE_SYMBOL := &"lunge_symbol"
const WAVE_OUTCOME := &"wave_outcome"

var _seen: Dictionary = {}
var _coaching := &""
var _coaching_visible := false
var first_reward_room := ""

func seen(lesson: StringName) -> bool:
	return _seen.has(lesson)

func mark(lesson: StringName) -> void:
	_seen[lesson] = true

func coach(lesson: StringName) -> bool:
	if lesson != _coaching:
		_coaching = lesson
		_coaching_visible = not lesson.is_empty() and not seen(lesson)
		if _coaching_visible:
			mark(lesson)
	return _coaching_visible
