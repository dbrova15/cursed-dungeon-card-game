extends Node

const Menu := preload("res://game/ui/menu/MainMenu.tscn")
const COUNTS := [20, 1, 6, 30, 7, 21]

var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var menu := Menu.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var help: ScrollContainer = menu.get_node("%Help")
	var help_button: Button = menu.get_node("%OpenHelp")
	var catalog_button: Button = help.get_node("%CatalogButton")
	var catalog: VBoxContainer = help.get_node("%CardCatalog")
	var selector: OptionButton = catalog.get_node("%Category")
	var entries: VBoxContainer = catalog.get_node("%Entries")
	Localization.apply_locale("uk")
	await get_tree().process_frame
	check(help_button.text == "Правила", "Правила доступні з головного меню")
	help_button.pressed.emit()
	check(help.is_visible_in_tree() and help.has_focus(), "Відкриття правил зі штатного меню")
	await press_joy(JOY_BUTTON_DPAD_RIGHT)
	check(catalog_button.has_focus(), "Геймпад переводить фокус на каталог")
	await press_joy(JOY_BUTTON_A)
	check(catalog.is_visible_in_tree() and selector.item_count == COUNTS.size(), "Каталог відкривається з геймпада")
	await verify_category_navigation(selector)
	await verify_entries(catalog, selector, entries)
	await verify_hidden_localization(menu, entries)
	await verify_controls(menu, help, catalog_button, catalog)
	print("Правила й каталог · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_category_navigation(selector: OptionButton) -> void:
	await press_joy(JOY_BUTTON_DPAD_RIGHT)
	await press_joy(JOY_BUTTON_DPAD_DOWN)
	check(selector.has_focus(), "Геймпад переводить фокус на список категорій")
	await press_joy(JOY_BUTTON_A)
	check(selector.get_popup().visible, "Геймпад відкриває список категорій")
	await press_joy(JOY_BUTTON_DPAD_DOWN)
	await press_joy(JOY_BUTTON_A)
	check(selector.selected == 1 and not selector.get_popup().visible, "Геймпад вибирає категорію")

func verify_entries(catalog: VBoxContainer, selector: OptionButton, entries: VBoxContainer) -> void:
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		await get_tree().process_frame
		for category in COUNTS.size():
			selector.select(category)
			selector.item_selected.emit(category)
			await get_tree().process_frame
			check(entries.get_child_count() == COUNTS[category], "Повнота категорії · %s · %d" % [locale, category])
			check(selector.get_item_text(category) not in ["Text unavailable", "Текст недоступний", ""],
				"Назва категорії · %s · %d" % [locale, category])
			var titles := {}
			for row in entries.get_children():
				var header: Label = row.get_node("Content/Text/Title")
				var image: TextureRect = row.get_node("Content/Picture")
				var description: Label = row.get_node("Content/Text/Description")
				var effect: Label = row.get_node("Content/Text/Effect")
				check(header.text not in titles and not header.text.is_empty() and image.texture != null
					and image.texture != CatacombArt.NEUTRAL, "Унікальна картка з артом · %s · %s" % [locale, header.text])
				titles[header.text] = true
				for label: Label in [description, effect]:
					check(not label.text.is_empty() and "Text unavailable" not in label.text
						and "Текст недоступний" not in label.text,
						"Повний текст · %s · %s · %s" % [locale, header.text, label.name])
			check(catalog.is_visible_in_tree(), "Каталог доступний після зміни мови чи категорії")

func verify_hidden_localization(menu: Node, entries: VBoxContainer) -> void:
	menu.get_node("%Back").pressed.emit()
	Localization.apply_locale("uk")
	await get_tree().process_frame
	menu.get_node("%OpenHelp").pressed.emit()
	var title: Label = entries.get_child(0).get_node("Content/Text/Title")
	check(title.text == ContentText.title("reward", "bitter_potion"),
		"Каталог оновлюється після зміни мови в закритому меню правил")

func verify_controls(menu: Node, help: ScrollContainer, catalog_button: Button, catalog: Control) -> void:
	await press_joy(JOY_BUTTON_DPAD_DOWN)
	check(help.scroll_vertical > 0, "Каталог прокручується з геймпада")
	await press_joy(JOY_BUTTON_DPAD_RIGHT)
	check(catalog_button.has_focus(), "Перехід до кнопки каталогу з прокрученого списку")
	await press_joy(JOY_BUTTON_A)
	check(not catalog.visible and help.get_node("Sections/Goal").visible,
		"Повернення до коротких правил")
	await press_joy(JOY_BUTTON_B)
	check(not help.is_visible_in_tree() and menu.get_node("%OpenHelp").has_focus(), "Повернення до головного меню")

func press_joy(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
