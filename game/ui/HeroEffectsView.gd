extends Button

const ROW_CAPACITY := 3
const VISIBLE_EFFECTS := 5

@export_range(10, 18, 1) var effect_font_size := 14
@onready var first := $Content/First
@onready var second := $Content/Second

func render(metrics: Array[Dictionary]) -> void:
	first.clear_metrics()
	second.clear_metrics()
	$Content/Empty.visible = metrics.is_empty()
	second.visible = metrics.size() > ROW_CAPACITY
	BattleText.message($Content/Heading, "planning.hero_effects")
	BattleText.message($Content/Empty, "planning.no_effects")
	focus_mode = FOCUS_NONE if metrics.is_empty() else FOCUS_ALL
	if metrics.is_empty():
		BattleText.clear(self, &"tooltip_text")
		tooltip_text = ""
		return
	for index in mini(metrics.size(), VISIBLE_EFFECTS):
		var row: BoxContainer = first if index < ROW_CAPACITY else second
		add_effect(row, metrics[index])
	if metrics.size() > VISIBLE_EFFECTS:
		var extra := BattleStatusData.metric("health", "+%d" % (metrics.size() - VISIBLE_EFFECTS),
			"planning.more", {}, "", "planning.more")
		add_effect(second, extra)
	BattleText.bind(self, &"tooltip_text", RunText.status_details.bind(metrics))

func add_effect(row: BoxContainer, metric: Dictionary) -> void:
	var cell: Control = row.add_metric(metric.icon, "", "", false, metric.marker)
	cell.set_meta(&"status_detail", metric.detail)
	var label: Label = cell.get_node("Content/Metric/Value")
	label.add_theme_font_size_override("font_size", effect_font_size)
	label.visible = true
	BattleText.bind(label, &"text", effect_label.bind(metric))
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	BattleText.bind(cell, &"tooltip_text", RunText.status_detail.bind(metric))
	cell.custom_minimum_size = cell.get_node("Content").get_combined_minimum_size() + Vector2(6, 0)

func effect_label(metric: Dictionary) -> String:
	return "%s %s" % [Localization.text(metric.caption), metric.value]
