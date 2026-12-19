extends VBoxContainer

signal category_changed

const Entry := preload("res://game/ui/menu/HelpCardEntry.tscn")
const Content := preload("res://game/ui/menu/HelpCardContent.gd")
const CATEGORIES := ["card", "oath", "enemy", "intent", "event", "reward"]

@export var enemy_portrait_overrides: Dictionary[String, Texture2D]

@onready var category_picker: OptionButton = %Category
@onready var entries: VBoxContainer = %Entries
@onready var unavailable: Label = %Unavailable

var category := 0

func _ready() -> void:
	localize()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		localize()
		if visible:
			open()

func localize() -> void:
	category_picker.clear()
	category_picker.accessibility_name = Localization.text("help.catalog.category")
	for key: String in CATEGORIES:
		category_picker.add_item(Localization.text("help.catalog.category." + key))
	category_picker.select(category)
	unavailable.text = Localization.text("help.catalog.unavailable")

func select_category(index: int) -> void:
	category = index
	open()
	category_changed.emit()

func open() -> void:
	for entry in entries.get_children():
		entries.remove_child(entry)
		entry.queue_free()
	category_picker.disabled = Registry.cards_by_id.is_empty()
	unavailable.visible = category_picker.disabled
	if unavailable.visible:
		return
	var kind: String = CATEGORIES[category]
	match kind:
		"card": show_cards()
		"oath":
			for id: String in Registry.oaths_by_id:
				add_entry(Content.oath(id))
		"enemy", "intent": show_enemies(kind == "intent")
		"event":
			for id: String in Registry.events_by_id:
				add_entry(Content.event(id, Registry.difficulty_profiles.hardcore))
		"reward":
			for id: String in Registry.rewards_by_id:
				add_entry(Content.reward(id, Registry.difficulty_profiles.hardcore))

func show_cards() -> void:
	var starting: Array[String] = []
	for card: Dictionary in Registry.get_player_archetype("oathbearer").get("starting_deck", []):
		starting.append(card.card_id)
		add_entry(Content.card(card.card_id))
	for id: String in Registry.cards_by_id:
		if id not in starting:
			add_entry(Content.card(id))

func show_enemies(intents: bool) -> void:
	for id: String in Registry.enemies_by_id:
		if intents:
			var enemy := Registry.get_enemy(id)
			for slot in enemy.actions.size():
				add_entry(Content.intent(id, slot))
		else:
			add_entry(Content.enemy(id, enemy_portrait_overrides.get(id)))

func add_entry(data: Dictionary) -> void:
	var entry := Entry.instantiate() as PanelContainer
	entry.get_node("Content/Picture").texture = data.image
	entry.get_node("Content/Text/Title").text = data.title
	entry.get_node("Content/Text/Description").text = data.description
	entry.get_node("Content/Text/EffectHeading").text = Localization.text("help.catalog.effect")
	entry.get_node("Content/Text/Effect").text = data.effect
	entries.add_child(entry)
