extends ScrollContainer

const TOPICS := {
	"Goal": "goal",
	"Opening": "opening",
	"Combat": "combat",
	"Choices": "choices",
	"Hud": "hud",
}
const SCROLL_STEP := 40

@onready var catalog_button: Button = %CatalogButton
@onready var catalog: VBoxContainer = %CardCatalog

func _ready() -> void:
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	catalog_button.text = Localization.text("help.catalog.rules" if catalog.visible else "help.catalog.title")
	for topic: String in TOPICS:
		var section := $Sections.get_node(topic)
		var key: String = "help." + TOPICS[topic]
		section.get_node("Heading").text = Localization.text(key + ".title")
		section.get_node("Body").text = Localization.text(key + ".body")

func toggle_catalog() -> void:
	var opening := not catalog.visible
	catalog.visible = opening
	for topic: String in TOPICS:
		$Sections.get_node(topic).visible = not opening
	if opening:
		catalog.open()
	localize()
	scroll_vertical = 0
	grab_focus()

func reset_catalog_scroll() -> void:
	scroll_vertical = 0
	grab_focus()

func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up", true):
		scroll_vertical -= SCROLL_STEP
	elif event.is_action_pressed("ui_down", true):
		scroll_vertical += SCROLL_STEP
	elif event.is_action_pressed("ui_page_up", true):
		scroll_vertical -= int(size.y)
	elif event.is_action_pressed("ui_page_down", true):
		scroll_vertical += int(size.y)
	else:
		return
	accept_event()
