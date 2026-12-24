extends Control

signal resume_requested
signal transition_requested(action: StringName)

enum Page { HOME, LOAD, SETTINGS, HELP, CONFIRM }

@onready var home: VBoxContainer = %Actions
@onready var settings := %Settings
@onready var help := %Help
@onready var load_note: Label = %LoadNote
@onready var confirmation: PanelContainer = %Confirmation
@onready var cancel: Button = %Cancel
@onready var confirm: Button = %Confirm

var page := Page.HOME
var opener: Button
var pending: StringName
var has_unfinished_run := false
var transitioning := false
var start_error := false

func _ready() -> void:
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func open(unfinished: bool) -> void:
	has_unfinished_run = unfinished
	opener = null
	transitioning = false
	start_error = false
	show()
	show_page(Page.HOME)

func show_page(next: Page) -> void:
	page = next
	home.visible = page == Page.HOME
	settings.visible = page == Page.SETTINGS
	help.visible = page == Page.HELP
	load_note.visible = page == Page.LOAD
	confirmation.visible = page == Page.CONFIRM
	$Frame.visible = not confirmation.visible
	%Close.visible = page == Page.HOME
	%TitleInset.visible = %Close.visible
	%Back.visible = page in [Page.LOAD, Page.SETTINGS, Page.HELP]
	%StartError.visible = start_error and page == Page.HOME
	localize()
	match page:
		Page.HOME:
			var focus: Button = opener if opener != null else %Resume
			focus.grab_focus()
		Page.SETTINGS: settings.focus_first()
		Page.HELP: help.open()
		Page.LOAD: %Back.grab_focus()
		Page.CONFIRM: cancel.grab_focus()

func localize() -> void:
	var headings := ["pause.title", "menu.load", "menu.settings", "menu.help"]
	var heading: String = "pause.title" if page == Page.CONFIRM else headings[page]
	if page == Page.HELP and help.catalog.visible:
		heading = "help.catalog.title"
	%Title.text = Localization.text(heading)
	%Close.accessibility_name = Localization.text("pause.resume")
	%Close.tooltip_text = %Close.accessibility_name
	%Resume.text = Localization.text("pause.resume")
	%NewGame.text = Localization.text("pause.restart")
	%LoadGame.text = Localization.text("menu.load")
	%OpenSettings.text = Localization.text("menu.settings")
	%OpenHelp.text = Localization.text("menu.help")
	%ReturnToMenu.text = Localization.text("pause.return")
	%QuitGame.text = Localization.text("menu.quit")
	%Back.text = Localization.text("menu.back")
	%StartError.text = Localization.text("menu.start_unavailable") if start_error else ""
	load_note.text = Localization.text("menu.load_placeholder")
	if page == Page.CONFIRM:
		%ConfirmTitle.text = Localization.text("pause.confirm_title." + String(pending))
		%Warning.text = Localization.text("pause.warning")
		confirm.text = Localization.text(confirm_action_key(pending))
		cancel.text = Localization.text("pause.cancel")

func confirm_action_key(action: StringName) -> String:
	match action:
		&"restart": return "pause.restart"
		&"return": return "pause.return"
		_: return "menu.quit"

func request_transition(action: StringName, source: Button) -> void:
	if transitioning or page != Page.HOME:
		return
	opener = source
	if has_unfinished_run:
		pending = action
		show_page(Page.CONFIRM)
	else:
		send_transition(action)

func confirm_transition() -> void:
	if page == Page.CONFIRM and not transitioning:
		send_transition(pending)

func send_transition(action: StringName) -> void:
	transitioning = true
	transition_requested.emit(action)

func show_start_error() -> void:
	transitioning = false
	start_error = true
	show_page(Page.HOME)

func go_back() -> void:
	if transitioning:
		return
	if page == Page.HELP and help.go_back():
		return
	if page == Page.HOME:
		resume_requested.emit()
	else:
		show_page(Page.HOME)

func open_load() -> void:
	opener = %LoadGame
	show_page(Page.LOAD)

func open_settings() -> void:
	opener = %OpenSettings
	show_page(Page.SETTINGS)

func open_help() -> void:
	opener = %OpenHelp
	show_page(Page.HELP)

func restart() -> void:
	request_transition(&"restart", %NewGame)

func return_to_menu() -> void:
	request_transition(&"return", %ReturnToMenu)

func quit_game() -> void:
	request_transition(&"quit", %QuitGame)
