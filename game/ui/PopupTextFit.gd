extends RefCounted

static func fit(label: Label, width_limit: float) -> void:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var natural_width := font.get_multiline_string_size(
		label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	label.custom_minimum_size.x = minf(ceilf(natural_width), width_limit)
