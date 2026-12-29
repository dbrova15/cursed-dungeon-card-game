extends Button

@export var heading_key := ""
@export_range(0, 24, 1) var value_font_size := 0
@export var effect_tooltip: PanelContainer

func render(metrics: Array[Dictionary]) -> void:
	if effect_tooltip != null:
		effect_tooltip.hide()
	var effects := $Content/Row/Metrics
	effects.clear_metrics()
	visible = not metrics.is_empty()
	if metrics.is_empty():
		BattleText.clear(self, &"tooltip_text")
		return
	$Content/Row/Heading.visible = not heading_key.is_empty()
	if not heading_key.is_empty():
		BattleText.message($Content/Row/Heading, heading_key)
	for metric in metrics:
		var cell: Control = effects.add_metric(metric.icon, metric.value, metric.caption, false, metric.marker)
		cell.set_meta(&"status_detail", metric.detail)
		var number: Label = cell.get_node("Content/Metric/Value")
		if value_font_size > 0:
			number.add_theme_font_size_override("font_size", value_font_size)
		if metric.has("value_color"):
			number.add_theme_color_override("font_color", metric.value_color)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var detail := RunText.status_detail.bind(metric)
		if effect_tooltip == null:
			BattleText.bind(cell, &"tooltip_text", detail)
		else:
			cell.mouse_entered.connect(_show_effect_tooltip.bind(metric.get("hover_detail", detail)))
			cell.mouse_exited.connect(effect_tooltip.hide)
	BattleText.bind(self, &"tooltip_text", RunText.status_details.bind(metrics))

func _get_tooltip(_at_position: Vector2) -> String:
	return tooltip_text if effect_tooltip == null else ""

func _show_effect_tooltip(detail: Callable) -> void:
	var description: Label = effect_tooltip.get_node("Description")
	BattleText.bind(description, &"text", detail)
	effect_tooltip.show()

func fit_vertical_content() -> void:
	if $Content/Row/Metrics.vertical:
		size.y = $Content.get_combined_minimum_size().y
