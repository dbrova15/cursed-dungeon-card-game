extends Control

signal selected(id: String)
signal entry_requested(id: String)

const Marker := preload("res://game/ui/MazeMapMarker.tscn")
const MARKERS := {"entrance": "⌂", "enemy": "×", "event": "◆", "risky_event": "!", "recovery": "+", "boss": "✦"}

@export_range(64, 150, 1, "suffix:px") var cell_spacing := 86.0
@export_range(32, 80, 1, "suffix:px") var marker_size := 58.0
@export_range(0.1, 0.6, 0.01, "suffix:s") var reveal_seconds := 0.22
@export_range(0.5, 1.0, 0.05) var minimum_zoom := 0.65
@export_range(1.0, 3.0, 0.05) var maximum_zoom := 1.8
@export var passage_color := Color("#aa9b79")
@export var selection_color := Color("#e5dbb5")

@onready var graph: Control = $Graph

var buttons: Dictionary = {}
var enemy_portrait: Callable
var projection: Dictionary = {}
var selected_id := ""
var zoom := 1.0
var pan := Vector2.ZERO
var _visited: Dictionary = {}
var _known_edges: Array = []
var _new_edges: Array = []
var _edge_alpha := 1.0
var _edge_tween: Tween
var _dragging := false
var _manual_zoom := false

func present(map: Dictionary, reset_view: bool) -> void:
	projection = map
	var animate_reveal := not buttons.is_empty()
	var live: Dictionary = {}
	for entry: Dictionary in map.nodes:
		live[entry.id] = true
		var marker := buttons.get(entry.id) as Button
		var appeared := marker == null
		if appeared:
			marker = Marker.instantiate() as Button
			graph.add_child(marker)
			buttons[entry.id] = marker
			marker.pressed.connect(selected.emit.bind(entry.id))
			marker.gui_input.connect(on_marker_input.bind(marker, entry.id))
			marker.focus_entered.connect(on_focus.bind(entry.id))
		paint_marker(marker, entry)
		marker.size = Vector2.ONE * marker_size
		marker.position = Vector2(entry.cell) * cell_spacing - marker.size / 2
		if animate_reveal and (appeared or entry.visited and not _visited.get(entry.id, false)):
			marker.modulate.a = 0.0
			create_tween().tween_property(marker, "modulate:a", 1.0, reveal_seconds)
		_visited[entry.id] = entry.visited
	for id: String in buttons.keys():
		if not live.has(id):
			var marker: Button = buttons[id]
			graph.remove_child(marker)
			marker.queue_free()
			buttons.erase(id)
			_visited.erase(id)
	_new_edges = map.edges.filter(func(edge: Array) -> bool: return edge not in _known_edges) if animate_reveal else []
	_known_edges = map.edges.duplicate()
	if _edge_tween != null:
		_edge_tween.kill()
	_edge_alpha = 1.0
	if not _new_edges.is_empty():
		_edge_alpha = 0.0
		_edge_tween = create_tween()
		_edge_tween.tween_method(fade_edges, 0.0, 1.0, reveal_seconds)
	if reset_view:
		if not _manual_zoom:
			fit_known_rooms()
		else:
			center_on_current()
	else:
		apply_transform()
	graph.queue_redraw()

func on_marker_input(event: InputEvent, marker: Button, id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
		marker.accept_event()
		entry_requested.emit(id)

func paint_marker(marker: Button, entry: Dictionary) -> void:
	var portrait := marker.get_node("Portrait") as TextureRect
	var picture: Texture2D
	var enemy_id: String = entry.get("enemy_id", "")
	if entry.visited:
		if not enemy_id.is_empty():
			picture = enemy_portrait.call(enemy_id) if enemy_portrait.is_valid() else CatacombArt.texture(enemy_id)
		elif entry.get("content_group", "") == "event":
			var event := Registry.get_event(entry.content_id)
			picture = CatacombArt.texture(event.get("art_id", entry.content_id))
	portrait.texture = picture
	portrait.visible = picture != null
	portrait.get_node("DefeatedShade").visible = entry.get("resolved", false) and not enemy_id.is_empty()
	marker.get_node("Nervat").visible = not entry.visited and not entry.boss_hint
	marker.get_node("CurrentPosition").visible = entry.id == projection.current_id
	marker.get_node("Completed").visible = entry.get("resolved", false) and entry.get("kind") != "entrance"
	marker.get_node("Revisit").visible = entry.get("revisit_due", false)
	var kind: String = entry.get("kind", "")
	var type_badge := marker.get_node("TypeBadge") as Label
	type_badge.visible = picture != null and kind in ["recovery", "boss"]
	type_badge.text = MARKERS.get(kind, "")
	marker.text = "✦" if entry.boss_hint else MARKERS.get(entry.get("kind"), "") if picture == null else ""
	marker.self_modulate = Color.WHITE if entry.accessible or entry.id == projection.current_id else Color("#beb5a0")

func draw_graph() -> void:
	for edge: Array in projection.get("edges", []):
		var first: Button = buttons[edge[0]]
		var second: Button = buttons[edge[1]]
		var color := passage_color
		if edge in _new_edges:
			color.a *= _edge_alpha
		graph.draw_line(first.position + first.size / 2, second.position + second.size / 2, color, 3.0, true)
	var selection := buttons.get(selected_id) as Button
	if selection != null:
		var region := Rect2(selection.position, selection.size)
		graph.draw_rect(region.grow(9), selection_color, false, 1.6)

func fade_edges(alpha: float) -> void:
	_edge_alpha = alpha
	graph.queue_redraw()

func select(id: String) -> void:
	selected_id = id
	graph.queue_redraw()

func on_focus(id: String) -> void:
	reveal_marker(id)
	selected.emit(id)

func has_marker_focus() -> bool:
	return get_viewport().gui_get_focus_owner() in buttons.values()

func center_on_current() -> void:
	var marker := buttons.get(projection.get("current_id")) as Button
	if marker != null:
		pan = -(marker.position + marker.size / 2) * zoom
		apply_transform()

func reveal_marker(id: String) -> void:
	var marker := buttons.get(id) as Button
	if marker == null:
		return
	var position_in_view := graph.position + (marker.position + marker.size / 2) * zoom
	var inset := Vector2.ONE * marker_size * zoom * 0.65
	var leading_inset := inset
	if id == projection.current_id:
		var badge: Control = marker.get_node("CurrentPosition")
		leading_inset.y = maxf(inset.y, (marker.size.y / 2.0 - badge.position.y) * zoom)
	var clamped := position_in_view.clamp(leading_inset.min(size / 2), (size - inset).max(size / 2))
	pan += clamped - position_in_view
	apply_transform()

func change_zoom(factor: float) -> void:
	zoom_at(factor, size / 2)

func fit_known_rooms() -> void:
	if buttons.is_empty() or size.x <= marker_size or size.y <= marker_size:
		return
	var current: Button = buttons[projection.current_id]
	var badge: Control = current.get_node("CurrentPosition")
	var cells := known_bounds().grow(marker_size / 2.0)
	var bounds := cells.expand(current.position + badge.position).grow(16.0)
	zoom = clampf(minf(size.x / bounds.size.x, size.y / bounds.size.y), minimum_zoom, 1.0)
	pan = -bounds.get_center() * zoom
	apply_transform()

func known_bounds() -> Rect2:
	var first: Button = buttons.values()[0]
	var bounds := Rect2(first.position + first.size / 2, Vector2.ZERO)
	for marker: Button in buttons.values():
		bounds = bounds.expand(marker.position + marker.size / 2)
	return bounds

func zoom_at(factor: float, point: Vector2) -> void:
	_manual_zoom = true
	var target := clampf(zoom * factor, minimum_zoom, maximum_zoom)
	pan += (point - size / 2 - pan) * (1.0 - target / zoom)
	zoom = target
	apply_transform()

func apply_transform() -> void:
	if graph == null:
		return
	if not buttons.is_empty():
		var bounds := known_bounds()
		pan = pan.clamp(-bounds.end * zoom, -bounds.position * zoom)
	graph.position = size / 2 + pan
	graph.scale = Vector2.ONE * zoom

func pan_by(offset: Vector2) -> void:
	pan += offset
	apply_transform()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_at(1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15, event.position)
		else:
			return
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_dragging = false
			return
		pan_by(event.relative)
		accept_event()
