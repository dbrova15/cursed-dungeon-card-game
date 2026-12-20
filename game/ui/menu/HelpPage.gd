extends VBoxContainer

signal tab_changed

const TOPICS := {
	"Goal": "goal", "Hand": "hand", "Opening": "opening",
	"Combat": "combat", "Choices": "choices", "CardMarks": "card_marks", "Hud": "hud",
}
const SCROLL_STEP := 40
const BattleCardView := preload("res://game/ui/BattleCard.gd")
const CatalogContent := preload("res://game/ui/menu/HelpCardContent.gd")
const Effects := preload("res://game/ui/CardEffects.gd")

@onready var rules: ScrollContainer = %RulesScroll
@onready var rules_button: Button = %RulesButton
@onready var catalog_button: Button = %CatalogButton
@onready var catalog := %CardCatalog
@onready var sections: VBoxContainer = $RulesScroll/Sections

var rules_position := 0
var rules_focus: Control
var card_mark_symbols: Dictionary

func _ready() -> void:
	for topic: String in TOPICS:
		var shortcut := sections.get_node("Topics/" + topic) as Button
		shortcut.pressed.connect(go_to_topic.bind(topic))
		shortcut.focus_entered.connect(remember_rules_focus.bind(shortcut))
	rules.focus_entered.connect(remember_rules_focus.bind(rules))
	var cell := Effects.CELL.instantiate()
	card_mark_symbols = {
		"hero": legend_badge(cell.get_node("Content/Metric/Icon/HeroTarget")),
		"enemy": legend_badge(cell.get_node("Content/Metric/Icon/EnemyTarget")),
		"clock": Effects.CLOCK,
		"conditional": Effects.CONDITIONAL,
		"protected": Effects.PROTECTED,
	}
	cell.free()
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()

func localize() -> void:
	rules_button.text = Localization.text("menu.help")
	catalog_button.text = Localization.text("help.catalog.title")
	%TurnTitle.text = Localization.text("help.turn.title")
	for step in ["Intent", "Prepare", "EndTurn"]:
		sections.get_node("TurnSteps/%s/Text" % step).text = Localization.text("help.turn." + step.to_snake_case())
	for topic: String in TOPICS:
		var section := sections.get_node(topic)
		var key: String = "help." + TOPICS[topic]
		section.get_node("Heading").text = Localization.text(key + ".title")
		var arguments := card_mark_symbols if topic == "CardMarks" else {}
		section.get_node("Body").text = Localization.text(key + ".body", arguments)
		sections.get_node("Topics/" + topic).text = Localization.text(key + ".link")
	apply_example("Strike", "strike")
	apply_example("Defend", "defend")

func legend_badge(badge: Label) -> String:
	return "[color=#%s]%s[/color]" % [badge.get_theme_color("font_color").to_html(false), badge.text]

func apply_example(node_name: String, card_id: String) -> void:
	var row := sections.get_node("Examples/%s/Row" % node_name)
	row.get_parent().visible = Registry.cards_by_id.has(card_id)
	if row.get_parent().visible:
		row.get_node("Picture").texture = BattleCardView.card_art(card_id)
		row.get_node("Text/Title").text = ContentText.title("card", card_id)
		row.get_node("Text/Effect/Summary").text = CatalogContent.card_summary(Registry.get_card(card_id))

func open() -> void:
	if catalog.visible:
		show_rules()
	else:
		rules.grab_focus()

func show_catalog() -> void:
	if catalog.visible:
		return
	rules_position = rules.scroll_vertical
	catalog.open()
	rules.hide()
	catalog.show()
	rules_button.set_pressed_no_signal(false)
	catalog_button.set_pressed_no_signal(true)
	catalog.focus_entries()
	tab_changed.emit()

func show_rules() -> void:
	if not catalog.visible:
		return
	catalog.hide()
	rules.show()
	catalog_button.set_pressed_no_signal(false)
	rules_button.set_pressed_no_signal(true)
	if is_instance_valid(rules_focus):
		rules_focus.grab_focus()
	else:
		rules.grab_focus()
	rules.set_deferred("scroll_vertical", rules_position)
	tab_changed.emit()

func go_back() -> bool:
	if not catalog.visible:
		return false
	show_rules()
	return true

func remember_rules_focus(control: Control) -> void:
	rules_focus = control

func go_to_topic(topic: String) -> void:
	var section := sections.get_node(topic) as Control
	rules.grab_focus()
	rules.scroll_vertical = roundi(section.position.y)

func scroll_input(event: InputEvent, target_path: NodePath) -> void:
	var target := get_node(target_path) as ScrollContainer
	if event.is_action_pressed("ui_right"):
		catalog_button.grab_focus()
	elif event.is_action_pressed("ui_left"):
		rules_button.grab_focus()
	elif event.is_action_pressed("ui_up", true):
		target.scroll_vertical -= SCROLL_STEP
	elif event.is_action_pressed("ui_down", true):
		target.scroll_vertical += SCROLL_STEP
	elif event.is_action_pressed("ui_page_up", true):
		target.scroll_vertical -= int(target.size.y)
	elif event.is_action_pressed("ui_page_down", true):
		target.scroll_vertical += int(target.size.y)
	else:
		return
	target.accept_event()
