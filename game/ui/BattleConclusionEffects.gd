extends Control

enum Mode { IDLE, SEAL, VICTORY }

const SEAL_CRACK := [Vector2(-7, -12), Vector2(-3, -7), Vector2(-5, -2),
	Vector2(3, 4), Vector2(2, 8), Vector2(8, 13)]
const CHIP := [Vector2(-4, -2), Vector2(2, -4), Vector2(5, 0), Vector2(2, 4), Vector2(-3, 2)]
const DEBRIS_COUNT := 4

@export var enabled := true
@export var enemy_metrics: Control
@export var portrait_frame: Control
@export_range(0.25, 1.0, 0.01, "suffix:s") var seal_seconds := 0.52
@export_range(0.30, 1.2, 0.01, "suffix:s") var victory_seconds := 0.70
@export var seal_color := Color("c3b7a0")
@export var fracture_color := Color("ae9063")
@export var slate := Color("5b5140")
@export var stone_dark := Color("231d17")

var mode := Mode.IDLE
var elapsed := 0.0
var _anchor := Vector2.ZERO

func _ready() -> void:
	clear()

func play_contact(run: DungeonRun, battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	clear()
	if not enabled or result == null or run.hero.hp <= 0:
		return
	if result.seal_broken and battle.enemy.id == "enemy_bone_priest":
		var icon := _seal_icon()
		if icon != null:
			_anchor = _rect(icon).get_center()
			_start(Mode.SEAL)
	elif battle.hp == 0 and is_instance_valid(portrait_frame) and portrait_frame.is_visible_in_tree():
		var rect := _rect(portrait_frame)
		_anchor = rect.position + rect.size * Vector2(0.965, 0.24)
		_start(Mode.VICTORY)

func clear() -> void:
	mode = Mode.IDLE
	hide()
	set_process(false)

func _start(next: Mode) -> void:
	mode = next
	elapsed = 0.0
	show()
	set_process(true)
	queue_redraw()

func _duration() -> float:
	return seal_seconds if mode == Mode.SEAL else victory_seconds

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= _duration():
		clear()
	else:
		queue_redraw()

func _draw() -> void:
	var time := clampf(elapsed / _duration(), 0.0, 1.0)
	match mode:
		Mode.SEAL:
			_draw_seal(time)
		Mode.VICTORY:
			_draw_victory(time)

func _draw_seal(time: float) -> void:
	# Місце значка уточнюється після розкладки HUD при зміні фази.
	var icon := _seal_icon()
	if icon != null:
		_anchor = _rect(icon).get_center()
	var fade := 1.0 - smoothstep(0.30, 0.98, time)
	var crack := PackedVector2Array()
	var split := smoothstep(0.10, 0.53, time) * 2.5
	for point: Vector2 in SEAL_CRACK:
		crack.append(_anchor + point + Vector2(signf(point.x) * split, 0.0))
	draw_arc(_anchor, 12.0 + 2.0 * time, -2.85, -0.55, 20, Color(seal_color, fade * 0.70), 1.3, true)
	draw_polyline(crack, Color(stone_dark, fade), 2.8, true)
	draw_polyline(crack, Color(seal_color, fade), 1.05, true)
	draw_line(crack[3], _anchor + Vector2(11, 1), Color(seal_color, fade * 0.82), 1.0, true)
	draw_line(crack[2], _anchor + Vector2(-10, 2), Color(seal_color, fade * 0.72), 1.0, true)

func _draw_victory(time: float) -> void:
	var fade := 1.0 - smoothstep(0.42, 0.99, time)
	var edge := PackedVector2Array([_anchor + Vector2(5, -15), _anchor + Vector2(-3, -7),
		_anchor + Vector2(1, -1), _anchor + Vector2(-7, 5), _anchor + Vector2(3, 12)])
	draw_polyline(edge, Color(stone_dark, fade), 3.5, true)
	draw_polyline(edge, Color(fracture_color, fade * 0.8), 1.1, true)
	for i in DEBRIS_COUNT:
		var age := maxf(0.0, time - i * 0.05)
		var point := _anchor + Vector2(11.0 + i * 8.0, -12.0 + i * 4.0) * age
		point.y += 73.0 * age * age
		var size_factor := 1.0 - i * 0.12
		draw_set_transform(point, (i - 1.5) * age * 3.8, Vector2.ONE * size_factor)
		draw_colored_polygon(PackedVector2Array(CHIP), Color(slate, fade))
		draw_line(CHIP[0], CHIP[1], Color(fracture_color, 0.82 * fade), 1.3, true)
	draw_set_transform(Vector2.ZERO)

func _seal_icon() -> Control:
	if not is_instance_valid(enemy_metrics):
		return null
	for cell in enemy_metrics.get_children():
		if cell.get_meta(&"status_detail", "") == "status.immunity":
			return cell.get_node("Content/Metric/Icon") as Control
	return null

func _rect(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_rect()
