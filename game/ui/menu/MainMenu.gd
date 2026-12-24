extends Control

signal start_requested
signal tutorial_requested
signal quit_requested

enum Page { HOME, SETTINGS, HELP }

@onready var home: MarginContainer = %Home
@onready var submenu: MarginContainer = %Submenu
@onready var settings := %Settings
@onready var help := %Help
@onready var new_game: Button = %NewGame
@onready var tutorial: Button = %Tutorial
@onready var back: Button = %Back

var page := Page.HOME
var show_error := false
var last_home_action: Button

func _ready() -> void:
	show_home()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func _unhandled_input(event: InputEvent) -> void:
	if visible and page != Page.HOME and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()

func localize() -> void:
	new_game.text = Localization.text("menu.new_game")
	tutorial.text = Localization.text("menu.tutorial")
	%OpenSettings.text = Localization.text("menu.settings")
	%OpenHelp.text = Localization.text("menu.help")
	%QuitGame.text = Localization.text("menu.quit")
	back.text = Localization.text("menu.back")
	%StartError.text = Localization.text("menu.start_unavailable") if show_error or not GameRoot.ready_to_play else ""
	%StartError.visible = not %StartError.text.is_empty()
	var headings := ["menu.main", "menu.settings", "menu.help"]
	var heading: String = "help.catalog.title" if page == Page.HELP and help.catalog.visible else headings[page]
	%PageTitle.text = Localization.text(heading)

func show_home() -> void:
	show()
	page = Page.HOME
	home.show()
	submenu.hide()
	new_game.disabled = not GameRoot.ready_to_play
	tutorial.disabled = new_game.disabled
	localize()
	var focus := last_home_action if last_home_action != null else new_game
	if focus.disabled:
		focus = %OpenHelp
	focus.grab_focus()

func go_back() -> void:
	if page == Page.HELP and help.go_back():
		return
	show_home()

func show_start_error() -> void:
	show_error = true
	localize()

func show_page(next: Page, opener: Button) -> void:
	last_home_action = opener
	page = next
	home.hide()
	settings.visible = page == Page.SETTINGS
	help.visible = page == Page.HELP
	submenu.show()
	localize()
	match page:
		Page.SETTINGS: settings.focus_first()
		Page.HELP: help.open()
		_: back.grab_focus()

func request_start() -> void:
	last_home_action = new_game
	start_requested.emit()

func request_tutorial() -> void:
	last_home_action = tutorial
	tutorial_requested.emit()

func request_quit() -> void:
	quit_requested.emit()

func open_settings() -> void:
	show_page(Page.SETTINGS, %OpenSettings)

func open_help() -> void:
	show_page(Page.HELP, %OpenHelp)
