class_name BattleText
extends RefCounted

const SOURCES := &"_battle_text_sources"
const TITLE_SIZES := &"_battle_card_title_sizes"
const TITLE_WITH_LOWERED_COST := &"_battle_card_title_with_lowered_cost"

static func bind(target: Node, property: StringName, source: Callable) -> void:
	var sources: Dictionary = target.get_meta(SOURCES, {}).duplicate()
	sources[property] = source
	target.set_meta(SOURCES, sources)
	apply(target, property, source)

static func message(target: Node, key: String, arguments: Dictionary = {}, property := &"text") -> void:
	bind(target, property, Localization.text.bind(key, arguments))

static func clear(target: Node, property := &"text") -> void:
	var sources: Dictionary = target.get_meta(SOURCES, {})
	sources.erase(property)
	target.set(property, "")

static func source_for(target: Node, property := &"text") -> Callable:
	var sources: Dictionary = target.get_meta(SOURCES, {})
	var current := str(target.get(property))
	return sources.get(property, func(): return current)

static func join(first: Callable, second: Callable, separator := "\n") -> String:
	var left: String = first.call()
	var right: String = second.call()
	return left if right.is_empty() else left + separator + right

static func apply(target: Node, property: StringName, source: Callable) -> void:
	var value: String = source.call()
	target.set(property, value)
	if property == &"text" and target.has_meta(TITLE_SIZES):
		fit_card_title(target, value)

static func fit_card_title(heading: Label, title: String) -> void:
	var sizes: Vector2i = heading.get_meta(TITLE_SIZES)
	var font := heading.get_theme_font("font")
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.x).x
	var font_size := sizes.x if width <= heading.size.x else mini(sizes.x, sizes.y)
	heading.add_theme_font_size_override("font_size", font_size)
	if heading.has_meta(TITLE_WITH_LOWERED_COST):
		var alignment: VerticalAlignment = heading.get_meta(TITLE_WITH_LOWERED_COST)
		if title.split(" ", false).size() == 1:
			var word_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if word_width > heading.size.x:
				alignment = VERTICAL_ALIGNMENT_TOP
		heading.vertical_alignment = alignment

static func refresh_tree(node: Node) -> void:
	var sources: Dictionary = node.get_meta(SOURCES, {})
	for property in sources:
		apply(node, property, sources[property])
	for child in node.get_children():
		refresh_tree(child)

static func copy_sources(original: Node, copy: Node) -> void:
	if original.has_meta(SOURCES):
		copy.set_meta(SOURCES, original.get_meta(SOURCES).duplicate())
	if original.has_meta(TITLE_SIZES):
		copy.set_meta(TITLE_SIZES, original.get_meta(TITLE_SIZES))
	if original.has_meta(TITLE_WITH_LOWERED_COST):
		copy.set_meta(TITLE_WITH_LOWERED_COST, original.get_meta(TITLE_WITH_LOWERED_COST))
	for i in original.get_child_count():
		copy_sources(original.get_child(i), copy.get_child(i))
