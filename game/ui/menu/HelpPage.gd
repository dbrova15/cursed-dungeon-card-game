extends ScrollContainer

const TOPICS := ["goal", "opening", "combat", "choices", "hud"]
const SCROLL_STEP := 40

func _ready() -> void:
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	for index in TOPICS.size():
		var section := $Sections.get_child(index)
		var key: String = "help." + TOPICS[index]
		section.get_node("Heading").text = Localization.text(key + ".title")
		section.get_node("Body").text = Localization.text(key + ".body")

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
