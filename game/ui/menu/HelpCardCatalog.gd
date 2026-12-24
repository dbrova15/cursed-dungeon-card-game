extends VBoxContainer

const Entry := preload("res://game/ui/menu/HelpCardEntry.tscn")
const Content := preload("res://game/ui/menu/HelpCardContent.gd")
const CATEGORIES := ["card", "oath", "enemy", "intent", "event", "reward"]
const SCROLL_STEP := 40

@export var enemy_portrait_overrides: Dictionary[String, Texture2D]
@export_range(600, 880, 10, "suffix:px") var wide_category_width := 690

@onready var category_picker: OptionButton = %Category
@onready var category_tabs: HBoxContainer = %CategoryTabs
@onready var scroll: ScrollContainer = %EntriesScroll
@onready var entries: VBoxContainer = %Entries
@onready var unavailable: Label = %Unavailable

var category := 0

func _ready() -> void:
	for index in CATEGORIES.size():
		(category_tabs.get_child(index) as Button).pressed.connect(select_category.bind(index))
	localize()
	refresh_category_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()
		if visible:
			open()

func localize() -> void:
	category_picker.clear()
	category_picker.accessibility_name = Localization.text("help.catalog.category")
	for index in CATEGORIES.size():
		var key: String = CATEGORIES[index]
		var title := Localization.text("help.catalog.category." + key)
		category_picker.add_item(title)
		var tab := category_tabs.get_child(index) as Button
		tab.text = Localization.text("help.catalog.tab." + key)
		tab.accessibility_name = title
	sync_selection()
	unavailable.text = Localization.text("help.catalog.unavailable")

func refresh_category_layout() -> void:
	if not is_node_ready():
		return
	var wide := size.x >= wide_category_width
	var focused := get_viewport().gui_get_focus_owner()
	var focus_on_hidden_category := (wide and focused == category_picker) or (
		not wide and focused != null and category_tabs.is_ancestor_of(focused))
	category_tabs.visible = wide
	category_picker.visible = not wide
	if focus_on_hidden_category and not category_picker.disabled:
		focus_category()

func focus_entries() -> void:
	scroll.grab_focus()

func focus_category() -> void:
	if category_picker.disabled:
		focus_entries()
	elif category_tabs.visible:
		(category_tabs.get_child(category) as Button).grab_focus()
	else:
		category_picker.grab_focus()

func scroll_entries(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up", true) and scroll.scroll_vertical == 0:
		focus_category()
	elif event.is_action_pressed("ui_up", true):
		scroll.scroll_vertical -= SCROLL_STEP
	elif event.is_action_pressed("ui_down", true):
		scroll.scroll_vertical += SCROLL_STEP
	elif event.is_action_pressed("ui_page_up", true):
		scroll.scroll_vertical -= int(scroll.size.y)
	elif event.is_action_pressed("ui_page_down", true):
		scroll.scroll_vertical += int(scroll.size.y)
	else:
		return
	scroll.accept_event()

func select_category(index: int) -> void:
	if index < 0 or index >= CATEGORIES.size() or index == category:
		return
	category = index
	sync_selection()
	open()
	scroll.scroll_vertical = 0

func sync_selection() -> void:
	category_picker.select(category)
	for index in category_tabs.get_child_count():
		(category_tabs.get_child(index) as Button).set_pressed_no_signal(index == category)

func open() -> void:
	for entry in entries.get_children():
		entries.remove_child(entry)
		entry.queue_free()
	category_picker.disabled = Registry.cards_by_id.is_empty()
	for tab: Button in category_tabs.get_children():
		tab.disabled = category_picker.disabled
	unavailable.visible = category_picker.disabled
	if unavailable.visible:
		return
	match CATEGORIES[category]:
		"card":
			show_cards()
		"oath":
			for id: String in Registry.oaths_by_id:
				add_entry(Content.oath(id))
		"enemy", "intent":
			show_enemies(CATEGORIES[category] == "intent")
		"event":
			for id: String in Registry.events_by_id:
				add_entry(Content.event(id, Registry.difficulty_profiles.hardcore), "", "help.catalog.outcomes")
		"reward":
			for id: String in Registry.rewards_by_id:
				add_entry(Content.reward(id, Registry.difficulty_profiles.hardcore))

func show_cards() -> void:
	var starting: Array[String] = []
	for card: Dictionary in Registry.get_player_archetype("oathbearer").get("starting_deck", []):
		starting.append(card.card_id)
		add_card(card.card_id)
	for id: String in Registry.cards_by_id:
		if id not in starting:
			add_card(id)

func add_card(id: String) -> void:
	var model := Registry.get_card(id)
	var data := Content.card(id)
	var summary := Content.card_summary(model)
	var effects: Dictionary = model.effects
	if effects.size() == 1 and (effects.has("damage") or effects.has("block")):
		data.effect = ""
	add_entry(data, summary, "")

func show_enemies(intents: bool) -> void:
	for id: String in Registry.enemies_by_id:
		if not intents:
			add_entry(Content.enemy(id, enemy_portrait_overrides.get(id)))
			continue
		var group_title := Label.new()
		group_title.theme_type_variation = &"Heading"
		group_title.text = ContentText.title("enemy", id)
		entries.add_child(group_title)
		var enemy := Registry.get_enemy(id)
		for slot in enemy.actions.size():
			add_entry(Content.intent(id, slot))

func add_entry(data: Dictionary, summary := "", heading := "help.catalog.effect") -> void:
	var entry := Entry.instantiate() as PanelContainer
	entry.get_node("Content/Picture").texture = data.image
	var labels := entry.get_node("Content/Text")
	labels.get_node("Title").text = data.title
	labels.get_node("Summary").text = summary
	labels.get_node("Summary").visible = not summary.is_empty()
	labels.get_node("Description").text = data.description
	labels.get_node("EffectHeading").text = Localization.text(heading) if not heading.is_empty() else ""
	labels.get_node("EffectHeading").visible = not heading.is_empty()
	labels.get_node("Effect").text = data.effect
	labels.get_node("Effect").visible = not data.effect.is_empty()
	entries.add_child(entry)
