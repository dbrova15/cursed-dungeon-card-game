extends Node

const Menu := preload("res://game/ui/menu/MainMenu.tscn")
const COUNTS := [20, 1, 6, 30, 7, 21]
const CARD_CATEGORY := 0
const INTENT_CATEGORY := 3
const EVENT_CATEGORY := 4

var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var menu := Menu.instantiate()
	add_child(menu)
	Localization.apply_locale("uk")
	await frames()
	var help: Control = menu.get_node("%Help")
	var rules: ScrollContainer = help.get_node("%RulesScroll")
	var catalog_button: Button = help.get_node("%CatalogButton")
	var catalog: Control = help.get_node("%CardCatalog")
	var entries: VBoxContainer = catalog.get_node("%Entries")
	var category_picker: OptionButton = catalog.get_node("%Category")
	var category_tabs: HBoxContainer = catalog.get_node("%CategoryTabs")
	var catalog_scroll: ScrollContainer = catalog.get_node("%EntriesScroll")
	var help_button: Button = menu.get_node("%OpenHelp")
	var heading: Label = menu.get_node("%PageTitle")
	check(help_button.text == "Правила", "Правила доступні з головного меню")
	help_button.pressed.emit()
	await frames()
	check(rules.is_visible_in_tree() and rules.has_focus() and rules.get_node("%TurnTitle").text == "Як проходить хід",
		"Правила відкривають коротку інструкцію й приймають фокус")
	await press_joy(JOY_BUTTON_DPAD_DOWN)
	var rules_position := rules.scroll_vertical
	check(rules_position > 0, "Хрестовина прокручує правила")
	await press_joy(JOY_BUTTON_DPAD_RIGHT)
	check(catalog_button.has_focus(), "Хрестовина переходить до вкладки каталогу")
	await press_joy(JOY_BUTTON_A)
	await frames()
	check(catalog.is_visible_in_tree() and heading.text == "Каталог карт"
		and catalog_scroll.has_focus() and category_tabs.visible and not category_picker.visible
		and catalog_button.button_pressed and not help.get_node("%RulesButton").button_pressed,
		"На широкому екрані каталог відкривається з постійними категоріями")
	await verify_wide_categories(catalog)
	await verify_entries(catalog, category_picker, entries)
	await verify_narrow_categories(menu.get_node("%Submenu"), catalog, category_picker, category_tabs)
	await verify_hidden_localization(help, catalog, entries)
	await press_joy(JOY_BUTTON_B)
	await frames()
	check(rules.visible and not catalog.visible and rules.has_focus() and rules.scroll_vertical == rules_position
		and heading.text == Localization.text("menu.help"), "B повертає до тієї самої позиції в правилах")
	catalog_button.pressed.emit()
	menu.get_node("%Back").pressed.emit()
	await frames()
	check(rules.visible and not catalog.visible and rules.scroll_vertical == rules_position,
		"Кнопка Назад і B мають однаковий шлях")
	var shortcuts := rules.get_node("Sections/Topics")
	shortcuts.get_node("Hand").pressed.emit()
	await frames()
	var hand_y: float = rules.get_node("Sections/Hand").get_global_rect().position.y
	check(absf(hand_y - rules.get_global_rect().position.y) <= 2.0, "Зміст прокручує до стартової руки")
	await verify_card_marks(rules)
	await press_joy(JOY_BUTTON_B)
	check(not help.is_visible_in_tree() and help_button.has_focus(), "B із правил повертає до головного меню")
	menu.free()
	print("Правила й каталог · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_card_marks(rules: ScrollContainer) -> void:
	var legend := rules.get_node_or_null("Sections/CardMarks") as VBoxContainer
	check(legend != null, "У правилах є окремий розділ позначок карт")
	if legend == null:
		return
	var shortcut: Button = rules.get_node("Sections/Topics/CardMarks")
	var heading: Label = legend.get_node("Heading")
	var body: RichTextLabel = legend.get_node("Body")
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		await frames()
		shortcut.pressed.emit()
		await frames()
		var ukrainian := locale == "uk"
		var expected_title := "Позначки карт" if ukrainian else "Card Symbols"
		var visible_text := body.get_parsed_text()
		check(shortcut.text == expected_title and heading.text == expected_title and rules.has_focus()
			and absf(legend.get_global_rect().position.y - rules.get_global_rect().position.y) <= 2.0,
			"Зміст відкриває перекладений розділ позначок карт (%s)" % locale)
		var hero_icon := "Блакитна піктограма" if ukrainian else "blue icon"
		var enemy_icon := "Мідна піктограма" if ukrainian else "copper icon"
		check(body.bbcode_enabled and "[color=#a6ceff]" + hero_icon in body.text
			and "[color=#f2a28b]" + enemy_icon in body.text
			and "●" not in visible_text and "◆" not in visible_text and "→?" in visible_text
			and "◷" in visible_text and "▣" in visible_text,
			"Довідка пояснює кольори піктограм і значки часу, умови та печатки (%s)" % locale)
		check(("при пробитті" if ukrainian else "on hp loss") in visible_text.to_lower()
			and "+25%" in visible_text and "−20%" in visible_text and "1 HP" in visible_text,
			"Приклади пояснюють відсотки, ціль і умову втрати HP (%s)" % locale)
		check(("× «Підготовка»" if ukrainian else "× with “Preparation”") in visible_text
			and ("Базовий намір виконується" if ukrainian else "The base intent still resolves") in visible_text,
			"Правила пояснюють скасування підготовки й виконання базового наміру (%s)" % locale)
		check(("↑ біля шкоди" if ukrainian else "↑ next to damage") in visible_text
			and ("посилення вже враховано" if ukrainian else "already includes the increase") in visible_text,
			"Правила пояснюють, що золота стрілка позначає вже враховане посилення (%s)" % locale)
		check(("Щит ½ під другим мечем" if ukrainian else "The shield with ½ beneath the second sword") in visible_text
			and ("округленням униз" if ukrainian else "halved and rounded down") in visible_text,
			"Правила пояснюють позначку пролому між двома ударами (%s)" % locale)

func verify_wide_categories(catalog: Control) -> void:
	var tabs: HBoxContainer = catalog.get_node("%CategoryTabs")
	await press_joy(JOY_BUTTON_DPAD_UP)
	check((tabs.get_child(CARD_CATEGORY) as Button).has_focus(), "Вгору переходить зі списку до категорій")
	await press_joy(JOY_BUTTON_DPAD_RIGHT)
	await press_joy(JOY_BUTTON_A)
	check(catalog.category == 1 and (tabs.get_child(1) as Button).has_focus()
		and (tabs.get_child(1) as Button).button_pressed and not (tabs.get_child(0) as Button).button_pressed,
		"Зміна категорії хрестовиною зберігає фокус і один активний стан")
	await press_joy(JOY_BUTTON_DPAD_DOWN)
	var scroll: ScrollContainer = catalog.get_node("%EntriesScroll")
	check(scroll.has_focus(), "Хрестовина повертається з категорії до переліку")
	catalog.select_category(CARD_CATEGORY)
	await frames()
	var top := tabs.get_global_rect().position.y
	await press_joy(JOY_BUTTON_DPAD_DOWN)
	check(scroll.scroll_vertical > 0 and is_equal_approx(tabs.get_global_rect().position.y, top),
		"Перелік прокручується, категорії залишаються на місці")

func verify_narrow_categories(panel: Control, catalog: Control, selector: OptionButton, tabs: HBoxContainer) -> void:
	panel.anchor_left = 0.24
	panel.anchor_right = 0.76
	await frames()
	check(selector.visible and not tabs.visible, "Вузька панель має список категорій")
	catalog.focus_category()
	await press_joy(JOY_BUTTON_A)
	check(selector.get_popup().visible, "Геймпад відкриває список категорій")
	await press_joy(JOY_BUTTON_DPAD_UP)
	await press_joy(JOY_BUTTON_A)
	await frames()
	check(selector.selected == EVENT_CATEGORY and not selector.get_popup().visible
		and catalog.get_node("%EntriesScroll").scroll_vertical == 0,
		"Геймпад вибирає категорію і повертає список нагору")

func verify_hidden_localization(help: Control, catalog: Control, entries: VBoxContainer) -> void:
	catalog.select_category(5)
	help.show_rules()
	Localization.apply_locale("uk")
	await frames()
	help.show_catalog()
	await frames()
	var title: Label = entries.get_child(0).get_node("Content/Text/Title")
	check(title.text == ContentText.title("reward", "bitter_potion"),
		"Прихований каталог оновлює переклади й пам’ятає категорію")

func verify_entries(catalog: Control, selector: OptionButton, entries: VBoxContainer) -> void:
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		await frames()
		for category in COUNTS.size():
			catalog.select_category(category)
			await frames()
			var rows := entries.get_children().filter(func(node: Node): return node is PanelContainer)
			check(rows.size() == COUNTS[category], "Повнота категорії · %s · %d" % [locale, category])
			check(selector.get_item_text(category) not in ["Text unavailable", "Текст недоступний", ""],
				"Назва категорії · %s · %d" % [locale, category])
			for row: PanelContainer in rows:
				verify_entry(row, category, locale)
			if category == INTENT_CATEGORY:
				var groups := entries.get_children().filter(func(node: Node): return node is Label)
				check(groups.size() == Registry.enemies_by_id.size(), "Окрема група намірів для кожного ворога")
			if category == CARD_CATEGORY:
				var first: Label = rows[0].get_node("Content/Text/Summary")
				check(first.visible and first.text == ("1 ЕН · 6 шкоди" if locale == "uk" else "1 energy · 6 damage"),
					"Короткий ефект Удару відповідає даним гри")

func verify_entry(row: PanelContainer, category: int, locale: String) -> void:
	var text := row.get_node("Content/Text")
	var image: TextureRect = row.get_node("Content/Picture")
	var title: String = text.get_node("Title").text
	check(not title.is_empty() and image.texture != null and image.texture != CatacombArt.NEUTRAL,
		"Картка з артом · %s · %s" % [locale, title])
	var description: Label = text.get_node("Description")
	var effect: Label = text.get_node("Effect")
	var summary: Label = text.get_node("Summary")
	check(is_localized(description.text), "Опис · %s · %s" % [locale, title])
	check(is_localized(effect.text) if effect.visible else category == CARD_CATEGORY and is_localized(summary.text),
		"Ігровий ефект · %s · %s" % [locale, title])
	var heading: Label = text.get_node("EffectHeading")
	if category == CARD_CATEGORY:
		check(not heading.visible, "Ігровий ефект без повторюваного заголовка · " + title)
	elif category == EVENT_CATEGORY:
		check(heading.visible and heading.text == Localization.text("help.catalog.outcomes"),
			"Варіанти й наслідки позначено окремо · " + title)

func is_localized(value: String) -> bool:
	return not value.is_empty() and "Text unavailable" not in value and "Текст недоступний" not in value

func frames() -> void:
	for frame in 3:
		await get_tree().process_frame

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
