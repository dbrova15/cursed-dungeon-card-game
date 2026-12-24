extends ScrollContainer

@export_range(1, 10, 1, "suffix:%") var controller_volume_step := 5
@export var settings_panel: Control
@export_range(0.0, 0.2, 0.005) var expanded_vertical_inset := 0.045

@onready var language_buttons: Array[Button] = [%Ukrainian, %English]
@onready var audio_mixer: GridContainer = %AudioMixer
@onready var standard_panel_anchors := Vector2(settings_panel.anchor_top, settings_panel.anchor_bottom) \
	if settings_panel != null else Vector2.ZERO

var save_error := false
var volume_dragging := false
var volume_needs_save := false

func _ready() -> void:
	%DisplayMode.visible = OS.has_feature("pc")
	for bus in GamePreferences.AUDIO_BUSES:
		var slider := volume_slider(bus)
		slider.value_changed.connect(change_volume.bind(bus))
		slider.gui_input.connect(adjust_controller_volume.bind(slider))
		slider.drag_started.connect(begin_volume_drag)
		slider.drag_ended.connect(finish_volume_drag)
	localize()
	update_panel_visibility()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	%LanguageLabel.text = Localization.text("settings.language")
	%DisplayModeLabel.text = Localization.text("settings.display")
	%Windowed.text = Localization.text("settings.display.windowed")
	%Fullscreen.text = Localization.text("settings.display.fullscreen")
	%SoundLabel.text = Localization.text("settings.sound")
	for bus in GamePreferences.AUDIO_BUSES:
		var label := audio_mixer.get_node("%sLabel" % bus) as Label
		label.text = Localization.text("settings.volume." + bus.to_lower())
		volume_slider(bus).accessibility_name = label.text
	for index in language_buttons.size():
		var button := language_buttons[index]
		var current: bool = Localization.LOCALES[index] == GameRoot.preferences.locale
		button.set_pressed_no_signal(current)
		var name_key: String = "settings.language_name." + Localization.LOCALES[index]
		var language_name := Localization.text(name_key)
		button.text = Localization.text("settings.language_current", {"language": language_name}) if current else language_name
		button.accessibility_name = button.text
	refresh_display_mode()
	refresh_volumes()
	refresh_status()

func focus_first() -> void:
	refresh_display_mode()
	refresh_volumes()
	var index := Localization.LOCALES.find(GameRoot.preferences.locale)
	language_buttons[index].grab_focus()

func choose_language(id: String) -> void:
	save_error = GameRoot.preferences.set_language(id) != OK
	Localization.apply_locale(GameRoot.preferences.locale)
	refresh_status()

func choose_display_mode(fullscreen: bool) -> void:
	save_error = GameRoot.set_fullscreen(fullscreen) != OK
	refresh_display_mode()
	refresh_status()

func refresh_display_mode() -> void:
	%Windowed.set_pressed_no_signal(not GameRoot.preferences.fullscreen)
	%Fullscreen.set_pressed_no_signal(GameRoot.preferences.fullscreen)

func volume_slider(bus: StringName) -> HSlider:
	return audio_mixer.get_node(NodePath(bus)) as HSlider

func refresh_volumes() -> void:
	for bus in GamePreferences.AUDIO_BUSES:
		var percent: int = GameRoot.preferences.audio_volume(bus)
		volume_slider(bus).set_value_no_signal(percent)
		show_volume(bus, percent)

func show_volume(bus: StringName, percent: int) -> void:
	var label := audio_mixer.get_node("%sValue" % bus) as Label
	label.text = "%d%%" % percent

func adjust_controller_volume(event: InputEvent, slider: HSlider) -> void:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion) or not slider.has_focus():
		return
	var direction := int(event.is_action_pressed("ui_right", true)) - int(event.is_action_pressed("ui_left", true))
	if direction == 0:
		return
	slider.value = clampf(slider.value + direction * controller_volume_step, slider.min_value, slider.max_value)
	slider.accept_event()

func change_volume(value: float, bus: StringName) -> void:
	var percent := roundi(value)
	var error := GameRoot.set_audio_volume(bus, percent, not volume_dragging)
	show_volume(bus, percent)
	if volume_dragging:
		volume_needs_save = true
	else:
		save_error = error != OK
		refresh_status()

func begin_volume_drag() -> void:
	volume_dragging = true

func finish_volume_drag(_value_changed: bool = false) -> void:
	volume_dragging = false
	if volume_needs_save:
		volume_needs_save = false
		save_error = GameRoot.preferences.save_values() != OK
		refresh_status()

func update_panel_visibility() -> void:
	if not is_node_ready():
		return
	var showing := is_visible_in_tree()
	if settings_panel != null:
		var insets := Vector2(expanded_vertical_inset, 1.0 - expanded_vertical_inset)
		var anchors := insets if showing else standard_panel_anchors
		settings_panel.set_anchor(SIDE_TOP, anchors.x, true)
		settings_panel.set_anchor(SIDE_BOTTOM, anchors.y, true)
	if not showing:
		finish_volume_drag()

func refresh_status() -> void:
	%SaveStatus.visible = save_error
	%SaveStatus.text = Localization.text("settings.save_failed") if save_error else ""
