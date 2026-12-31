extends Control

signal annotation_regions_changed

const Effects := preload("res://game/ui/CardEffects.gd")
const ATLAS := preload("res://game/assets/art/catacombs/card_effects.svg")
const SLOTS := {"damage": 0, "block": 1, "energy": 2, "arrow": 3, "corruption": 4, "health": 5, "draw": 7}
const PALE := Color("#efe7d0")
const GOLD := Color("#d9bf84")
const SEPARATOR := Color("#514932")
const GAP := 4.0
const SIDE_MARKER_GAP := 2.0
const CONDITION_MARKER_GAP := 2.0
const SECONDARY_ICON_SIZE := 10.0
const SECONDARY_VALUE_SIZE := 10
const TIMING_CAPTION_BOTTOM_INSET := 2.0

@export_range(8.0, 16.0) var marker_size := 10.0
@export_range(8.0, 16.0) var compact_marker_size := 9.0
@export_range(8.0, 20.0) var compact_icon_size := 14.0
@export_range(8, 16) var condition_font_size := 9
@export_range(8, 16) var timing_caption_font_size := 10
@export var timing_caption_color := Color("#c5def3")
@export_range(20.0, 48.0) var stacked_row_height := 37.0
@export_range(20.0, 48.0) var inline_row_height := 32.0

var metrics: Array[Dictionary] = []
var prefer_side_markers := false
var compact_icons := false
var track_annotation_regions := false
var annotation_regions: Array[Dictionary] = []

func present(new_metrics: Array[Dictionary], use_side_markers := false, use_compact_icons := false) -> void:
	metrics = new_metrics
	prefer_side_markers = use_side_markers
	compact_icons = use_compact_icons
	visible = not metrics.is_empty()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		queue_redraw()

func required_height(allow_inline_row: bool) -> float:
	if not allow_inline_row or not markers_beside_values():
		return stacked_row_height
	var height := inline_row_height
	var font := get_theme_default_font()
	for metric in metrics:
		if not condition_caption(metric).is_empty():
			height = maxf(height, ceilf(metric_height(font, metric) + font.get_height(condition_font_size)))
		if metric.has("caption_key"):
			var caption_height := font.get_height(timing_caption_font_size)
			height = maxf(height, ceilf(metric_height(font, metric) + caption_height + TIMING_CAPTION_BOTTOM_INSET))
	return height

func contents_fit() -> bool:
	if metrics.is_empty():
		return true
	var widths := column_widths(get_theme_default_font(), icon_size(), markers_beside_values())
	return columns_fit(widths)

func markers_beside_values() -> bool:
	return prefer_side_markers and columns_fit(column_widths(get_theme_default_font(), icon_size(), true))

func columns_fit(widths: Array[float]) -> bool:
	return sum_widths(widths) + (metrics.size() - 1) * divider_gap() <= size.x

func _draw() -> void:
	annotation_regions.clear()
	if metrics.is_empty():
		return
	var font := get_theme_default_font()
	var symbol_size := icon_size()
	var side_markers := markers_beside_values()
	var widths := column_widths(font, symbol_size, side_markers)
	var gap := divider_gap()
	var separators := (metrics.size() - 1) * gap
	var padding := maxf(0.0, (size.x - sum_widths(widths) - separators) / float(metrics.size() * 2))
	var cursor := 0.0
	var has_lower_row := metrics.any(func(metric: Dictionary) -> bool:
		return metric.has("secondary") or metric.has("caption_key") or metric.has("lower_tags"))
	var primary_center := size.y * (0.36 if has_lower_row else 0.5)
	for index in metrics.size():
		var metric := metrics[index]
		var x := cursor + padding
		var center := Vector2(x + widths[index] * 0.5, size.y * 0.77)
		if metric.has("caption_key") or metric.has("lower_tags"):
			x += (widths[index] - metric_width(font, metric, symbol_size, side_markers)) * 0.5
		draw_metric(font, metric, Vector2(x, primary_center), symbol_size, side_markers)
		draw_lower_row(font, metric, center)
		cursor += widths[index] + padding * 2
		if index < metrics.size() - 1:
			var line_x := cursor + gap / 2
			draw_line(Vector2(line_x, 4), Vector2(line_x, size.y - 4), SEPARATOR, 1)
			cursor += gap
	if track_annotation_regions:
		annotation_regions_changed.emit()

func icon_size() -> float:
	if compact_icons:
		return compact_icon_size
	return 13.0 if metrics.size() > 2 else 16.0

func column_widths(font: Font, symbol_size: float, side_markers: bool) -> Array[float]:
	var widths: Array[float] = []
	for metric in metrics:
		var width := metric_width(font, metric, symbol_size, side_markers)
		var condition := condition_caption(metric)
		if not condition.is_empty():
			width = maxf(width, condition_width(font, condition))
		if metric.has("secondary"):
			width = maxf(width, secondary_metric_width(font, metric.secondary.value))
		if metric.has("caption_key"):
			width = maxf(width, caption_width(font, Localization.text(metric.caption_key), timing_caption_font_size))
		if metric.has("lower_tags"):
			width = maxf(width, markers_width(font, metric.lower_tags))
		widths.append(width)
	return widths

func metric_width(font: Font, metric: Dictionary, symbol_size: float, side_markers: bool) -> float:
	var value_width := number_width(font, metric_value(metric))
	var tags_width := markers_width(font, metric.tags)
	var contents := maxf(value_width, tags_width)
	if side_markers and tags_width > 0.0:
		contents = value_width + SIDE_MARKER_GAP + tags_width
	return ceilf(symbol_size + value_gap() + contents)

func metric_value(metric: Dictionary) -> String:
	var key: String = metric.get("value_key", "")
	return metric.value if key.is_empty() else Localization.text(key, {"amount": metric.value})

func condition_caption(metric: Dictionary) -> String:
	var key: String = metric.get("condition_key", "")
	return "" if key.is_empty() else Localization.text(key)

func condition_marker_width(font: Font) -> float:
	return ceilf(font.get_string_size(Effects.CONDITIONAL, HORIZONTAL_ALIGNMENT_LEFT, -1, condition_font_size).x)

func caption_width(font: Font, caption: String, font_size: int) -> float:
	return ceilf(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)

func condition_width(font: Font, condition: String) -> float:
	return condition_marker_width(font) + CONDITION_MARKER_GAP + caption_width(font, condition, condition_font_size)

func sum_widths(widths: Array[float]) -> float:
	var total := 0.0
	for width in widths:
		total += width
	return total

func draw_metric(font: Font, metric: Dictionary, position: Vector2, symbol_size: float, side_markers: bool) -> void:
	var target: String = metric.target
	var tone := Effects.HERO_COLOR if target == "hero" else Effects.ENEMY_COLOR if target == "enemy" else PALE
	var x := position.x
	var center_y := position.y
	var condition := condition_caption(metric)
	if side_markers and not condition.is_empty():
		var upper_width := metric_width(font, metric, symbol_size, side_markers)
		var lower_width := condition_width(font, condition)
		var condition_x := x + maxf(0.0, (upper_width - lower_width) * 0.5)
		draw_metric_condition(font, condition, Vector2(condition_x, center_y + metric_height(font, metric) * 0.5), tone)
		x += maxf(0.0, (lower_width - upper_width) * 0.5)
		center_y -= font.get_height(condition_font_size) * 0.5
	elif not side_markers and not metric.tags.is_empty():
		center_y -= 5.0
	var icon_position := Vector2(x, center_y - symbol_size * 0.5)
	draw_atlas(metric.icon, icon_position, symbol_size, tone)
	x += symbol_size + value_gap()
	var value := metric_value(metric)
	draw_centered_text(font, value, x, center_y, value_size(value), PALE)
	var marker_position := Vector2(x, center_y + 12.0)
	if not metric.tags.is_empty():
		if side_markers:
			marker_position = Vector2(x + number_width(font, value) + SIDE_MARKER_GAP, center_y)
		draw_markers(font, metric.tags, marker_position, active_marker_size())
	if track_annotation_regions:
		var marker_size_px := active_marker_size()
		annotation_regions.append({
			"icon": Rect2(icon_position, Vector2.ONE * symbol_size),
			"number": Rect2(x, center_y - symbol_size * 0.5, number_width(font, value), symbol_size),
			"marker": Rect2(marker_position - Vector2(0, marker_size_px * 0.5), Vector2.ONE * marker_size_px)
				if not metric.tags.is_empty() else Rect2(),
		})

func draw_lower_row(font: Font, metric: Dictionary, center: Vector2) -> void:
	if metric.has("secondary"):
		draw_secondary_metric(font, metric.secondary, center)
	elif metric.has("lower_tags"):
		var width := markers_width(font, metric.lower_tags)
		draw_markers(font, metric.lower_tags, center - Vector2(width * 0.5, 0), active_marker_size())
	elif metric.has("caption_key"):
		var caption := Localization.text(metric.caption_key)
		var x := center.x - caption_width(font, caption, timing_caption_font_size) * 0.5
		var bottom_y := size.y - TIMING_CAPTION_BOTTOM_INSET - font.get_height(timing_caption_font_size) * 0.5
		draw_centered_text(font, caption, x, minf(center.y, bottom_y), timing_caption_font_size, timing_caption_color)

func secondary_metric_width(font: Font, value: String) -> float:
	return SECONDARY_ICON_SIZE + value_gap() + font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, SECONDARY_VALUE_SIZE).x

func draw_secondary_metric(font: Font, metric: Dictionary, center: Vector2) -> void:
	var x := center.x - secondary_metric_width(font, metric.value) * 0.5
	var tone := Effects.HERO_COLOR if metric.target == "hero" else PALE
	draw_atlas(metric.icon, Vector2(x, center.y - SECONDARY_ICON_SIZE * 0.5), SECONDARY_ICON_SIZE, tone)
	draw_centered_text(font, metric.value, x + SECONDARY_ICON_SIZE + value_gap(), center.y, SECONDARY_VALUE_SIZE, PALE)

func draw_metric_condition(font: Font, condition: String, position: Vector2, tone: Color) -> void:
	draw_centered_text(font, Effects.CONDITIONAL, position.x, position.y, condition_font_size, GOLD)
	var caption_x := position.x + condition_marker_width(font) + CONDITION_MARKER_GAP
	draw_centered_text(font, condition, caption_x, position.y, condition_font_size, tone)

func metric_height(font: Font, metric: Dictionary) -> float:
	return maxf(icon_size(), font.get_height(value_size(metric_value(metric))))

func number_width(font: Font, value: String) -> float:
	return ceilf(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, value_size(value)).x)

func value_size(value: String) -> int:
	return 13 if metrics.size() > 2 or value.ends_with("%") else 15

func value_gap() -> float:
	return 1.0 if compact_icons or metrics.size() > 2 else 2.0

func divider_gap() -> float:
	return 3.0 if metrics.size() > 2 else GAP

func active_marker_size() -> float:
	return compact_marker_size if compact_icons else marker_size

func markers_width(font: Font, markers: Array) -> float:
	var icon_size := active_marker_size()
	var width := 0.0
	var text_size := roundi(icon_size)
	for marker: String in markers:
		width += icon_size if marker in ["arrow", "clock", "crack", "damage"] \
			else ceilf(font.get_string_size(marker, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x)
		width += 1.0
	return maxf(0.0, width - 1.0)

func draw_markers(font: Font, markers: Array, origin: Vector2, icon_size: float) -> void:
	var x := origin.x
	for marker: String in markers:
		var corner := Vector2(x, origin.y - icon_size / 2.0)
		match marker:
			"arrow", "damage":
				draw_atlas(marker, corner, icon_size, GOLD)
			"clock":
				draw_clock(corner, icon_size)
			"crack":
				draw_cracked_shield(corner, icon_size)
			_:
				var text_size := roundi(icon_size)
				draw_centered_text(font, marker, x, origin.y, text_size, GOLD)
				x += ceilf(font.get_string_size(marker, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x) + 1.0
				continue
		x += icon_size + 1.0

func draw_atlas(symbol: String, position: Vector2, extent: float, tone: Color) -> void:
	draw_texture_rect_region(ATLAS, Rect2(position, Vector2.ONE * extent),
		Rect2(float(SLOTS[symbol]) * 20.0, 0, 20, 20), tone, false, true)

func draw_centered_text(font: Font, text: String, x: float, center_y: float, fontsize: int, color: Color) -> void:
	var baseline := center_y + (font.get_ascent(fontsize) - font.get_descent(fontsize)) / 2.0
	draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fontsize, color)

func draw_clock(origin: Vector2, extent: float) -> void:
	var center := origin + Vector2.ONE * extent / 2.0
	draw_arc(center, extent * 0.35, 0, TAU, 20, GOLD, 1.0, true)
	draw_polyline(PackedVector2Array([center + Vector2(0, -extent * 0.22), center,
		center + Vector2(extent * 0.20, 0)]), GOLD, 1.0, true)

func draw_cracked_shield(origin: Vector2, extent: float) -> void:
	draw_glyph_path(origin, extent, [Vector2(0.13,0.25), Vector2(0.46,0.11), Vector2(0.57,0.37),
		Vector2(0.39,0.49), Vector2(0.52,0.66), Vector2(0.39,0.82), Vector2(0.22,0.65), Vector2(0.13,0.25)])
	draw_glyph_path(origin, extent, [Vector2(0.62,0.13), Vector2(0.87,0.25), Vector2(0.79,0.61),
		Vector2(0.71,0.76), Vector2(0.51,0.92), Vector2(0.66,0.65), Vector2(0.53,0.49),
		Vector2(0.71,0.38), Vector2(0.62,0.13)])

func draw_glyph_path(origin: Vector2, extent: float, shape: Array) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in shape:
		points.append(origin + point * extent)
	draw_polyline(points, GOLD, 0.9, true)
