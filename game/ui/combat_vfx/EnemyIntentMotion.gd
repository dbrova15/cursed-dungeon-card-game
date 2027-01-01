extends RefCounted

const Catalog := preload("res://game/ui/combat_vfx/BattleMotionCatalog.gd")
const Strokes := preload("res://game/ui/combat_vfx/BattleMotionStrokes.gd")

const HIT_GAP := 0.18
const STRIKE_SECONDS := 0.35
const MAX_DURATION := HIT_GAP + STRIKE_SECONDS

var profile: Catalog.Motion
var impacts: Array[Dictionary] = []
var prepared := false
var gained_block := 0
var strength := 1.0
var _guardian := false
var _second_phase := false
var _specialized := false
var _announced_hits := 0
var _announced_block := false
var _opening: Dictionary
var _strokes: Strokes

func _init(strokes: Strokes) -> void:
	_strokes = strokes

func arm(catalog: Catalog, run: DungeonRun, specialized: bool) -> void:
	clear()
	var battle := run.battle
	profile = catalog.enemy_motion(battle.enemy.id, battle.intent_slot)
	_guardian = run.archetype_id == "oathbearer"
	_second_phase = battle.enemy.id == "enemy_bone_priest" and not battle.seal
	_specialized = specialized
	_opening = battle.intent
	_announced_hits = int(_opening.get("hits", 0))
	_announced_block = int(_opening.get("block", 0)) > 0

func confirm(result: DungeonBattle.TurnResult) -> void:
	impacts = hits_for(result, _announced_hits)
	gained_block = result.enemy_block_gained
	prepared = result.preparation_events.any(func(event: Dictionary) -> bool: return event.kind in ["created", "refreshed"])
	var outcome: Dictionary = result.response if not result.response.is_empty() else _opening
	var phase_bonus := _second_phase and outcome.has("damage_after_seal")
	strength = 1.21 if phase_bonus or outcome.get("empowered", false) else 1.0
	if int(outcome.get("conditional_bonus", 0)) > 0 or int(outcome.get("preparation_damage", 0)) > 0:
		strength += 0.14

static func hits_for(result: DungeonBattle.TurnResult, announced_hits: int) -> Array[Dictionary]:
	if not result.incoming_impacts.is_empty():
		return result.incoming_impacts
	if int(result.response.get("hits", announced_hits)) != 1:
		return []
	return [{
		"blocked": result.hero_block_used,
		"hp_lost": maxi(0, result.hero_hp_lost - result.periodic_hero_hp),
		"broken_before": result.hero_block_broken,
	}]

func clear() -> void:
	profile = null
	impacts = []
	prepared = false
	gained_block = 0
	strength = 1.0

func is_specialized() -> bool:
	return _specialized

func forecast_brace(result: DungeonBattle.TurnResult) -> bool:
	return not _specialized and _guardian and result != null and 		(result.hero_block_used > 0 or result.hero_block_after_response > 0)

func approach(picture: Rect2, time: float, raised: bool) -> void:
	if profile == null or _specialized:
		return
	# Замах обривається на контакті. Місце відповіді визначить фактичний результат.
	var source := picture.grow(-picture.size.x * 0.22)
	source.position += profile.axis * time * 9.0
	if _announced_hits > 0 or _announced_block:
		_strokes.play(profile, source, time * 0.69, 0.58, false)
	if raised:
		_strokes.impacts.shield(_shield_anchor(picture), picture.size.y, time, 0.0, false, profile.tint)

func contact(picture: Rect2, elapsed: float, raised_after: bool) -> void:
	if profile == null or _specialized:
		return
	for index in impacts.size():
		var age := elapsed - index * HIT_GAP
		if age <= 0.0 or age >= STRIKE_SECONDS or (index + 1 < impacts.size() and age >= HIT_GAP):
			continue
		_draw_hit(picture, impacts[index], age / (HIT_GAP if index + 1 < impacts.size() else STRIKE_SECONDS), index)
	if impacts.is_empty() or gained_block > 0 or prepared:
		_draw_posture(picture, elapsed)
	if raised_after and impacts.is_empty():
		_strokes.impacts.shield(_shield_anchor(picture), picture.size.y, 1.0, elapsed / STRIKE_SECONDS,
			false, profile.tint)

func _draw_hit(picture: Rect2, impact: Dictionary, beat: float, index: int) -> void:
	var blocked := int(impact.blocked) > 0
	var wounded := int(impact.hp_lost) > 0
	var anchor := _shield_anchor(picture)
	var contact_box := Rect2(anchor - picture.size * Vector2(0.74, 0.40), picture.size * Vector2(0.92, 0.80))
	_strokes.play(profile, contact_box, beat, strength, false, 1.0 if index == 0 else -1.0)
	if blocked:
		var point := anchor
		if _guardian:
			point = _strokes.impacts.shield(anchor, picture.size.y, 1.0, beat, wounded, profile.tint, true)
		_strokes.impacts.sparks(point, beat, 11, profile.tint)
	if wounded:
		var delay := 0.2 if blocked else 0.0
		var wound_time := (beat - delay) / (1.0 - delay)
		var wound := anchor - Vector2(0.62, 0.0) * picture.size.y
		_strokes.impacts.wound(wound, picture.size.y * 0.68, wound_time)
		_strokes.marks.spray(wound, wound_time, picture.size.y, true)

func _draw_posture(picture: Rect2, elapsed: float) -> void:
	var time := (elapsed - (0.12 if not impacts.is_empty() else 0.0)) / 0.34
	if time <= 0.0 or time >= 1.0:
		return
	if impacts.is_empty() or (gained_block > 0 and profile.form == Catalog.Motion.Form.BONE):
		_strokes.play(profile, picture, time, strength, false)
	if gained_block > 0:
		_strokes.impacts.edge(picture, time, profile.tint, true)
	if prepared:
		_strokes.impacts.rim(picture, time, profile.tint)

func _shield_anchor(picture: Rect2) -> Vector2:
	return Vector2(picture.position.x - 12.0, picture.get_center().y)
