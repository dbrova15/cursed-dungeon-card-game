extends ScrollContainer

@export var show_next_run_hint := false

@onready var difficulty_buttons: Array[Button] = [%Easy, %Standard, %Hardcore]
@onready var language_buttons: Array[Button] = [%Ukrainian, %English]

var save_error := false

func _ready() -> void:
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	%DifficultyLabel.text = Localization.text("settings.difficulty")
	%NextRun.visible = show_next_run_hint
	%NextRun.text = Localization.text("pause.difficulty_hint")
	%LanguageLabel.text = Localization.text("settings.language")
	%SoundLabel.text = Localization.text("settings.sound")
	%SoundNote.text = Localization.text("settings.sound_placeholder")
	for index in difficulty_buttons.size():
		var id: String = ContentCheck.PROFILES[index]
		difficulty_buttons[index].text = ContentText.difficulty(id)
		difficulty_buttons[index].set_pressed_no_signal(id == GameRoot.preferences.difficulty_id)
	for index in language_buttons.size():
		language_buttons[index].set_pressed_no_signal(Localization.LOCALES[index] == GameRoot.preferences.locale)
	refresh_status()

func focus_first() -> void:
	var index := ContentCheck.PROFILES.find(GameRoot.preferences.difficulty_id)
	difficulty_buttons[index].grab_focus()

func choose_difficulty(id: String) -> void:
	save_error = GameRoot.preferences.set_difficulty(id) != OK
	refresh_status()

func choose_language(id: String) -> void:
	save_error = GameRoot.preferences.set_language(id) != OK
	Localization.apply_locale(GameRoot.preferences.locale)
	refresh_status()

func refresh_status() -> void:
	%SaveStatus.visible = save_error
	%SaveStatus.text = Localization.text("settings.save_failed") if save_error else ""
