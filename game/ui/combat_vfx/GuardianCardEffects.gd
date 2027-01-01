extends RefCounted

const Arena := preload("res://game/ui/ArenaPlay.gd")
const Catalog := preload("res://game/ui/combat_vfx/BattleMotionCatalog.gd")
const Strokes := preload("res://game/ui/combat_vfx/BattleMotionStrokes.gd")
const FLESHLESS := ["enemy_catacomb_whisper", "enemy_bone_hound", "enemy_bone_priest"]
const SETTLE_SPACING := 0.72

var surface: Control
var arena: Arena
var strokes: Strokes
var catalog: Catalog

func _init(layer: Control, board: Arena, motions: Catalog, shield: Strokes.Impacts.ShieldStyle) -> void:
	surface = layer
	arena = board
	catalog = motions
	strokes = Strokes.new(layer, shield)

func motion_offsets(result: DungeonBattle.TurnResult) -> Array[Vector2]:
	var offsets: Array[Vector2] = []
	for report in result.card_effects:
		var motion: Catalog.Motion = catalog.cards.get(report.id)
		offsets.append(motion.recoil if motion != null else Vector2.ZERO)
	return offsets

func draw(result: DungeonBattle.TurnResult, enemy_picture: Rect2, enemy_id: String, time: float) -> void:
	var row := mini(result.card_effects.size(), arena.staged.size())
	for index in row:
		var beat := time * (1.0 + SETTLE_SPACING * (row - 1.0)) - SETTLE_SPACING * index
		if beat <= 0.0 or beat >= 1.0:
			continue
		var report := result.card_effects[index]
		var profile: Catalog.Motion = catalog.cards.get(report.id)
		if profile == null:
			continue
		var card := arena.staged[index]
		var picture := local_rect(card.get_node("Picture"))
		_draw_card(profile, report, picture, enemy_picture, enemy_id, beat)

func _draw_card(profile: Catalog.Motion, report: Dictionary, source: Rect2, target: Rect2,
		enemy_id: String, time: float) -> void:
	var attack: Dictionary = report.get("attack", {})
	if not attack.is_empty():
		_draw_attack(profile, report, attack, source, target, enemy_id, time)
	else:
		strokes.play(profile, source, time, 1.0, false)
	var block_time := time if attack.is_empty() else (time - 0.31) / 0.69
	if int(report.get("block", 0)) > 0 and block_time > 0.0:
		# Внесок карти відгукується на її ободі. Сам щит веде контакт ворога.
		var brace := Rect2(source.position + source.size * Vector2(0.14, 0.73),
			Vector2(28.0, 21.0) * profile.force)
		strokes.impacts.rim(brace, block_time, profile.tint)

func _draw_attack(profile: Catalog.Motion, report: Dictionary, attack: Dictionary, source: Rect2,
		target: Rect2, enemy_id: String, time: float) -> void:
	var wounded := int(attack.hp_lost) > 0
	var blocked := int(attack.blocked) > 0
	var flesh := enemy_id not in FLESHLESS
	var bonus := int(attack.empower) + int(attack.vs_block) + int(attack.oath_block) + int(attack.vs_attack)
	var force := 1.0 + minf(0.41, bonus * 0.055)
	strokes.play(profile, target, time, force, wounded and flesh)
	if wounded:
		if flesh:
			strokes.marks.spray(target.get_center(), time, target.size.y * 0.80, false)
		else:
			strokes.marks.grit(target.get_center(), time, profile.tint.darkened(0.16), 0.51, target.size.y, false)
	if blocked or attack.get("immune", false):
		strokes.impacts.sparks(target.get_center() - Vector2(8.0, 5.0), time, 7, profile.tint)
	if report.get("disrupted", false):
		strokes.impacts.parry(target, time, profile.tint)
	if report.id in ["lab_break_stance", "lab_decisive_charge"]:
		strokes.impacts.footfall(source, time, profile.tint)
	if bonus > 0 and (attack.vs_block > 0 or attack.vs_attack > 0 or attack.oath_block > 0):
		strokes.impacts.edge(source, time, profile.tint, true)
	if report.get("status_applied", false):
		strokes.impacts.rim(Rect2(target.end.x - 16.0, target.position.y + 3.0, 26.0, 26.0), time, profile.tint)

func local_rect(control: Control) -> Rect2:
	return surface.get_global_transform().affine_inverse() * control.get_global_rect()
