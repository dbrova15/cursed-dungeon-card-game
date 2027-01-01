extends MarginContainer

const Lessons := preload("res://game/run/TutorialLessons.gd")
# Запис містить виноску, ціль на карті, ключ пояснення й за потреби напрямок підходу.
const CALLOUTS := {
	Lessons.FIRST_INTENT: [
		["Left/Top", "title", "tutorial.callout_title"],
		["Left/Bottom", "0/icon", "tutorial.callout_sword"],
		["Right/Bottom", "0/number", "tutorial.callout_damage"],
	],
	Lessons.DEFEND_SYMBOL: [
		["Right/Top", "cost", "tutorial.callout_cost"],
		["Left/Bottom", "0/icon", "tutorial.callout_shield"],
		["Right/Bottom", "0/number", "tutorial.callout_block"],
	],
	Lessons.STRIKE_SYMBOL: [
		["Right/Top", "cost", "tutorial.callout_cost"],
		["Left/Bottom", "0/icon", "tutorial.callout_sword"],
		["Right/Bottom", "0/number", "tutorial.callout_damage"],
	],
	Lessons.STANCE_SYMBOL: [
		["Left/Bottom", "0/icon", "tutorial.callout_enemy_block"],
		["Right/Bottom", "1/marker", "tutorial.callout_stance_arrow"],
	],
	Lessons.VOW_SYMBOL: [
		["Left/Bottom", "0/icon", "tutorial.callout_shield"],
		["Right/Bottom", "1/number", "tutorial.callout_vow"],
	],
	Lessons.WAVE_SYMBOL: [
		["Left/Bottom", "1/icon", "tutorial.callout_blight", "bottom"],
		["Right/Bottom", "1/marker", "tutorial.callout_crack"],
	],
	Lessons.LUNGE_SYMBOL: [
		["Left/Bottom", "0/number", "tutorial.callout_damage", "bottom"],
		["Right/Bottom", "1/marker", "tutorial.callout_condition", "top"],
	],
}
const NOTES := ["Left/Top", "Left/Bottom", "Right/Top", "Right/Bottom"]

@export var arrow_color := Color("#e3c47e")
@export_range(1.0, 4.0, 0.25) var arrow_width := 1.5
@export_range(4.0, 14.0, 1.0) var arrowhead_length := 7.0

@onready var card := $Layout/CardSlot/Card
@onready var _icons := card.get_node("Footer/IntentSymbols")
@onready var _effects := card.get_node("Footer/Effects")
@onready var _arrows: Control = $Arrows

var _callouts: Array = []

func _ready() -> void:
	_icons.track_annotation_regions = true
	_icons.annotation_regions_changed.connect(_arrows.queue_redraw)

func present_player(lesson: StringName, id: String) -> void:
	var model := Registry.get_card(id)
	card.show_localized_card(id, ContentText.title.bind("card", id),
		ContentText.field.bind("card", id, "description"), int(model.cost))
	present_annotations(lesson)

func present_intent(lesson: StringName, battle: DungeonBattle, art_id: String) -> void:
	var effects := battle.announced_response().duplicate(true)
	if lesson == Lessons.WAVE_SYMBOL:
		effects.displayed_blight = maxi(0, int(effects.corruption_on_hit) - int(battle.ignore_corruption))
	var intent := ContentText.intent.bind(battle.enemy.id, battle.intent_slot)
	card.show_localized_card(art_id, intent, func() -> String: return "", -1, effects)
	present_annotations(lesson)

func present_annotations(lesson: StringName) -> void:
	_callouts = CALLOUTS[lesson]
	for name: String in NOTES:
		BattleText.clear($Layout.get_node(name))
	if _icons.visible:
		watch_layout(_icons)
	for callout: Array in _callouts:
		var note: Label = $Layout.get_node(callout[0])
		BattleText.message(note, callout[2])
		watch_layout(note)
		watch_layout(target_control(callout[1]))
	_arrows.queue_redraw()

func watch_layout(control: Control) -> void:
	var node: Node = control
	while node is Control and node != self:
		if not node.item_rect_changed.is_connected(_arrows.queue_redraw):
			node.item_rect_changed.connect(_arrows.queue_redraw)
		node = node.get_parent()

func target_rect(target: String) -> Rect2:
	var control := target_control(target)
	if control != null:
		return control_rect(control)
	var parts := target.split("/")
	if parts.size() < 2:
		return Rect2()
	var regions: Array[Dictionary] = _icons.annotation_regions
	var index := int(parts[0])
	return to_arrows(_icons, regions[index].get(parts[1], Rect2())) if index < regions.size() else Rect2()

func target_control(target: String) -> Control:
	if target == "title":
		return card.get_node("Name")
	if target == "cost":
		return card.get_node("Badge")
	if _icons.visible:
		return null
	var parts := target.split("/")
	var index := int(parts[0])
	if index >= _effects.get_child_count():
		return null
	var content: Control = _effects.get_child(index).get_node("Content")
	match parts[1]:
		"icon":
			return content.get_node("Metric/Icon")
		"number":
			return content.get_node("Metric/Value")
		"marker":
			for path in ["Metric/Icon/CornerMarker", "Metric/Icon/Marker", "BadgeStrip/Badges/Marker"]:
				var marker: Label = content.get_node(path)
				if marker.is_visible_in_tree():
					return marker
	return null

func control_rect(control: Control) -> Rect2:
	return to_arrows(control, Rect2(Vector2.ZERO, control.size)) if control.visible else Rect2()

func to_arrows(control: Control, bounds: Rect2) -> Rect2:
	return (_arrows.get_global_transform_with_canvas().affine_inverse()
		* control.get_global_transform_with_canvas()) * bounds

func _draw_arrows() -> void:
	if not is_visible_in_tree():
		return
	for callout: Array in _callouts:
		var target := target_rect(callout[1])
		if not target.has_area():
			continue
		var note: Label = $Layout.get_node(callout[0])
		var bounds := control_rect(note)
		var on_left: bool = callout[0].begins_with("Left")
		var side := 1.0 if on_left else -1.0
		var font := note.get_theme_font("font")
		var font_size := note.get_theme_font_size("font_size")
		var line_height := font.get_height(font_size)
		var y := bounds.end.y - line_height * 0.5 if note.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM \
			else bounds.get_center().y
		var start := Vector2((bounds.end.x if on_left else bounds.position.x) + side * 6, y)
		var tip := Vector2((target.position.x if on_left else target.end.x) - side * 2, target.get_center().y)
		if callout.size() == 4:
			var approach_from_top: bool = callout[3] == "top"
			tip.x = target.get_center().x
			tip.y = target.position.y - 2 if approach_from_top else target.end.y + 2
			if approach_from_top:
				var text_size := font.get_multiline_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT,
					bounds.size.x, font_size, -1, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
				start.y = bounds.end.y - text_size + line_height * 0.5
		draw_arrow(start, tip, side)

func draw_arrow(start: Vector2, tip: Vector2, side: float) -> void:
	var elbow := start + Vector2(side * 12, 0)
	var direction := (tip - elbow).normalized()
	var tail := tip - direction * arrowhead_length
	var wing := direction.orthogonal() * arrowhead_length * 0.47
	_arrows.draw_polyline(PackedVector2Array([start, elbow, tip]), arrow_color, arrow_width, true)
	_arrows.draw_colored_polygon(PackedVector2Array([tip, tail + wing, tail - wing]), arrow_color)
