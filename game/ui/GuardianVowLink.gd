extends Control

const Impacts := preload("res://game/ui/GuardianImpacts.gd")
const Arena := preload("res://game/ui/ArenaPlay.gd")

@export var arena: Arena
@export var bronze := Color("eeb66d")
@export_range(0.30, 0.9, 0.01, "suffix:s") var forecast_seconds := 0.64
@export_range(0.16, 0.5, 0.01, "suffix:s") var approach_lead := 0.29
@export_range(6.0, 38.0, 1.0, "suffix:px") var arc_height := 23.0

@onready var strokes := Impacts.new(self)

var links: Array[Vector2i] = []
var pending: Array[int] = []
var elapsed := 0.0
var _signature: Array = []
var _approaching := false

func _ready() -> void:
	clear()

static func match_cards(result: DungeonBattle.TurnResult) -> Dictionary:
	var connected: Array[Vector2i] = []
	var unused: Array[int] = []
	for index in result.card_effects.size():
		var report := result.card_effects[index]
		if report.id == "vow":
			unused.append(index)
		if report.has("attack"):
			if report.attack.get("empower", 0) > 0:
				for source in unused:
					connected.append(Vector2i(source, index))
			unused.clear()
	return {"links": connected, "pending": unused if result.unused_empower > 0 else []}

func present(result: DungeonBattle.TurnResult) -> void:
	if result == null:
		clear()
		return
	var plan := match_cards(result)
	var signature: Array = []
	for pair: Vector2i in plan.links:
		signature.append([arena.staged[pair.x].get_instance_id(), arena.staged[pair.y].get_instance_id(), pair])
	for index: int in plan.pending:
		signature.append([arena.staged[index].get_instance_id(), index])
	if signature == _signature:
		return
	_signature = signature
	links.assign(plan.links)
	pending.assign(plan.pending)
	_start(false)

func prepare_contact(cues: Dictionary[Callable, float]) -> void:
	_stop()
	if not links.is_empty():
		cues[_start.bind(true)] = approach_lead

func clear() -> void:
	_stop()
	_signature.clear()
	links.clear()
	pending.clear()

func _start(approaching: bool) -> void:
	_approaching = approaching
	elapsed = 0.0
	visible = not links.is_empty() or not pending.is_empty()
	set_process(visible)
	queue_redraw()

func _stop() -> void:
	hide()
	set_process(false)

func _process(delta: float) -> void:
	if not _approaching and not arena.arrivals.is_empty():
		return
	elapsed = minf(elapsed + delta, _duration())
	if elapsed >= _duration():
		set_process(false)
		visible = not _approaching and not pending.is_empty()
	queue_redraw()

func _duration() -> float:
	return approach_lead if _approaching else forecast_seconds

func _draw() -> void:
	if not _approaching and not arena.arrivals.is_empty():
		return
	var progress := elapsed / _duration()
	var lit: Array[int] = []
	for connection in links:
		var source := _rect(connection.x)
		var target := _rect(connection.y)
		strokes.transfer(source, target, progress, bronze, arc_height)
		strokes.edge(source, progress * 2.2, bronze, true)
		if connection.y not in lit:
			strokes.edge(target, progress * 2.0 - 0.98, bronze, false)
			var bonus := _bonus_rect(connection.y)
			if bonus.has_area():
				strokes.energy_glint(bonus, progress * 2.4 - 1.4, bronze)
			lit.append(connection.y)
	if not _approaching:
		for index in pending:
			var rect := _rect(index)
			draw_circle(rect.position + Vector2(rect.size.x - 6.0, 4.0), 2.3, Color(bronze, 0.78), true, -1.0, true)
			strokes.edge(rect, progress, bronze, true)

func _rect(index: int) -> Rect2:
	return _local_rect(arena.staged[index])

func _bonus_rect(index: int) -> Rect2:
	var bonus := arena.staged[index].get_node("Forecast/Metrics/Empower") as Control
	return _local_rect(bonus) if bonus.is_visible_in_tree() else Rect2()

func _local_rect(control: Control) -> Rect2:
	return get_global_transform().affine_inverse() * control.get_global_rect()
