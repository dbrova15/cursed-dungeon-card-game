extends ScrollContainer

@onready var language_buttons: Array[Button] = [%Ukrainian, %English]
@onready var audio_mixer: GridContainer = %AudioMixer

var save_error := false
var volume_dragging := false
var volume_needs_save := false

func _ready() -> void:
	for bus in GamePreferences.AUDIO_BUSES:
		var slider := volume_slider(bus)
		slider.value_changed.connect(change_volume.bind(bus))
		slider.drag_started.connect(begin_volume_drag)
		slider.drag_ended.connect(finish_volume_drag)
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	%LanguageLabel.text = Localization.text("settings.language")
	%SoundLabel.text = Localization.text("settings.sound")
	for bus in GamePreferences.AUDIO_BUSES:
		var label := audio_mixer.get_node("%sLabel" % bus) as Label
		label.text = Localization.text("settings.volume." + bus.to_lower())
		volume_slider(bus).accessibility_name = label.text
	for index in language_buttons.size():
		language_buttons[index].set_pressed_no_signal(Localization.LOCALES[index] == GameRoot.preferences.locale)
	refresh_volumes()
	refresh_status()

func focus_first() -> void:
	refresh_volumes()
	var index := Localization.LOCALES.find(GameRoot.preferences.locale)
	language_buttons[index].grab_focus()

func choose_language(id: String) -> void:
	save_error = GameRoot.preferences.set_language(id) != OK
	Localization.apply_locale(GameRoot.preferences.locale)
	refresh_status()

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

func flush_hidden_volume() -> void:
	if is_node_ready() and not is_visible_in_tree():
		finish_volume_drag()

func refresh_status() -> void:
	%SaveStatus.visible = save_error
	%SaveStatus.text = Localization.text("settings.save_failed") if save_error else ""
