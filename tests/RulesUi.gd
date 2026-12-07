extends RefCounted

const P := DungeonRun.Phase
const DIARY_ART := "res://game/assets/art/catacombs/overgrown/forgotten_diary.webp"

var check: Callable
var click: Callable
var tree: SceneTree

func _init(assertion: Callable, mouse_click: Callable, scene_tree: SceneTree):
	check = assertion
	click = mouse_click
	tree = scene_tree

func verify(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	var bounds := Rect2(Vector2.ZERO, Vector2(1280, 720))
	run.start(19, "normal")
	run.encounter("enemy_rotting_guard")
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["corruption", "strike", "strike", "defend", "vow"])
	run.hero.hp = 2
	main.refresh()
	await tree.process_frame
	var version := run.revision
	await click.call(hud.hand.get_child(0))
	var confirm: Button = hud.actions.get_child(0)
	check.call(confirm.disabled and confirm.text == "Замінити · 2 HP" and "щонайменше 1 HP" in hud.info.text
		and hud.info.get_visible_line_count() == hud.info.get_line_count(), "UI показує смертельну ціну, причину й повний статус")
	await click.call(confirm)
	check.call(run.revision == version and run.hero.hp == 2 and run.phase == P.MULLIGAN, "Недоступна кнопка заміни не виконує команду")
	run.hero.hp = 32
	run.command("keep", [], run.revision)
	await verify_expanded_hand(main, hud)
	await verify_decisions(main, hud, bounds)
	await verify_forced_diary(main, hud)
	await verify_diary(main, hud, bounds)
	await verify_battle_rewards(main, hud, bounds)
	await verify_shortage(main, hud)
	await verify_battle_hud(main, hud)
	await verify_bone_priest(main, hud)

func verify_battle_hud(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.equipment.append("endurance_mark")
	run.encounter("enemy_fallen_acolyte")
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	main.refresh()
	await tree.process_frame
	await verify_top_strip(main, hud)
	var foe: Label = hud.get_node("Foe")
	var portrait: Rect2 = hud.get_node("EnemyNiche").get_global_rect()
	var health: Rect2 = hud.get_node("HealthFrame").get_global_rect()
	var health_label: Label = hud.get_node("EnemyVital")
	var orb: Control = hud.get_node("HeroVitals/Orb")
	var intent: Control = hud.intent_card
	check.call(foe.text == "Падший Послушник" and foe.get_line_count() == 2
		and foe.get_visible_line_count() == 2 and portrait.encloses(foe.get_global_rect())
		and portrait.end.y < health.position.y and health.encloses(health_label.get_global_rect()),
		"Довге ім’я повністю вміщується над окремою шкалою HP")
	check.call(health.end.y < intent.get_global_rect().position.y
		and intent.get_global_rect().end.y < orb.get_global_rect().position.y, "Шкала, намір і сфера розташовані з проміжками")
	var status: Control = hud.get_node("StatusStone")
	var sigil: Control = hud.get_node("StatusSigil")
	await move_pointer(hud.get_viewport(), sigil.get_global_rect().get_center())
	var sign_help: Control = hud.status_help
	var sign_shown := hud.get_viewport().gui_get_hovered_control() == status and sign_help.visible
	await move_pointer(hud.get_viewport(), Vector2(1060, 430))
	check.call(sign_shown and not sign_help.visible, "Підказка Знака з’являється над піктограмою й ховається після відведення")
	var battle_actions = hud.battle_actions
	var escape: Button = battle_actions.escape_button
	var finish: Button = battle_actions.end_turn_button
	check.call(escape.visible and finish.is_visible_in_tree() and escape.text.is_empty() and finish.text.is_empty()
		and escape.icon != null and finish.icon != null and escape.icon != finish.icon
		and escape.accessibility_name == "Втекти" and finish.accessibility_name == "Кінець ходу",
		"Піктограми замінюють підписи, назви дій у підказках і доступності")
	var finish_rect := finish.get_global_rect()
	var escape_rect := escape.get_global_rect()
	var viewport := hud.get_viewport_rect()
	var corruption: Control = hud.get_node("HeroVitals/BlightStone")
	check.call(finish_rect.size == Vector2(101, 101) and escape_rect.size == Vector2(56, 56)
		and viewport.encloses(finish_rect) and viewport.encloses(escape_rect)
		and not finish_rect.intersects(corruption.get_global_rect()) and not finish_rect.intersects(escape_rect),
		"Кінець ходу має розмір 101×101 й вміщується під показником Скверни")
	await move_pointer(hud.get_viewport(), escape.get_global_rect().get_center())
	await tree.process_frame
	var hint: PanelContainer = battle_actions.hint
	check.call(battle_actions.hint.visible and battle_actions.hint_title.text == "Втекти"
		and "Скверну" in battle_actions.hint_detail.text and hint.get_global_rect().end.y < escape.global_position.y,
		"Наведення на втечу показує її наслідок над кнопками")
	await move_pointer(hud.get_viewport(), finish.get_global_rect().get_center())
	var end_hint: bool = (battle_actions.hint.visible and battle_actions.hint_title.text == "Кінець ходу"
		and "підготовлені карти" in battle_actions.hint_detail.text)
	await move_pointer(hud.get_viewport(), Vector2(1060, 430))
	check.call(end_hint and not battle_actions.hint.visible, "Підказка кінця ходу змінюється й ховається поза кнопкою")
	var material: ShaderMaterial = hud.get_node("HeroVitals/Orb/OrbGlaze").material
	check.call(is_equal_approx(material.get_shader_parameter("fill_ratio"), 1.0), "Повна сфера при 32 HP")
	run.hero.hp = 12
	main.refresh()
	await tree.process_frame
	check.call(hud.get_node("HeroVitals/Vital").text == "HP\n12/32"
		and is_equal_approx(material.get_shader_parameter("fill_ratio"), 0.375), "Рідина й підпис оновлюються разом")
	await click.call(escape)
	check.call(run.phase == P.ESCAPE, "Кнопка з піктограмою відкриває штатне підтвердження втечі")
	await click.call(hud.choice_panel.choices.get_child(0))
	check.call(run.phase == P.PLAY and escape.is_visible_in_tree() and finish.is_visible_in_tree(),
		"Після скасування втечі доступні обидві бойові кнопки")
	run.encounter("enemy_bone_priest")
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	main.refresh()
	await tree.process_frame
	check.call(not escape.is_visible_in_tree() and finish.is_visible_in_tree(),
		"У бою з Кістяним Жерцем доступна лише кнопка кінця ходу")

func verify_bone_priest(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	var battle := run.battle
	var art_ids := ["enemy_bone_priest_touch_of_rot", "enemy_bone_priest_bone_ward",
		"enemy_bone_priest_wrath_of_the_rotting_god"]
	var picture: TextureRect = hud.intent_card.get_node("Picture")
	for action in 3:
		battle.begin_turn(action)
		main.refresh()
		check.call(picture.texture.resource_path == CatacombArt.ART_PATH % art_ids[action]
			and hud.intent_card.get_node("Name").text == ContentText.intent(battle.enemy.id, action),
			"Карта наміру Жерця має відповідні текстуру й назву · %d" % action)
	var foe: Label = hud.get_node("Foe")
	var portrait: TextureRect = hud.get_node("Portrait")
	check.call(foe.text == "Кістяний Жрець" and "печаті" in foe.tooltip_text
		and portrait.texture.resource_path == CatacombArt.ART_PATH % "enemy_seal_warden"
		and hud.enemy_phase.is_visible_in_tree()
		and hud.get_node("TopStrip").get_global_rect().encloses(hud.enemy_phase.get_global_rect())
		and hud.enemy_phase.get_visible_line_count() == hud.enemy_phase.get_line_count()
		and hud.enemy_phase.text == "I · Служитель Гнилого Бога"
		and "Воля Гнилого Бога" in hud.enemy_phase.tooltip_text,
		"HUD Жерця показує успадкований портрет, лор, фазу I та пасивну здібність")
	battle.hp = 1
	battle.prepared.assign(["strike", "strike"])
	battle.player.block = 14
	run.command("end", null, run.revision)
	run.face = 5
	run.finish_roll(run.roll_id)
	main.refresh()
	hud.journal.toggle_history()
	check.call(hud.enemy_phase.text == "II · Одержимий" and "18" in hud.intent_card.tooltip_text
		and "вичерпана" in hud.enemy_phase.tooltip_text and "Гнів Гнилого Бога" in hud.journal.history.text
		and "переходить у фазу Одержимого" in hud.journal.history.text
		and picture.texture.resource_path == CatacombArt.ART_PATH % art_ids[2],
		"Перехід Жерця оновлює фазу, показує намір на 18 і зберігає попередню дію в журналі")
	run.hero.hp = 32
	battle.prepared.assign(["strike"])
	run.command("end", null, run.revision)
	await verify_bone_priest_ending(main, hud)

func verify_bone_priest_ending(main: Node, hud: Control) -> void:
	var heading: Label = hud.get_node("DemoEnding/Insets/Text/Heading")
	var story: Label = hud.get_node("DemoEnding/Insets/Text/Story")
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		main.refresh()
		await tree.process_frame
		await tree.process_frame
		check.call(hud.demo_ending.visible and heading.text == Localization.text("ending.title")
			and story.text == Localization.text("ending.story") and story.get_line_count() == story.get_visible_line_count()
			and hud.demo_ending.get_global_rect().encloses(story.get_global_rect()) and not hud.decision_popup.visible,
			"Текст фіналу повністю доступний без нагород · " + locale)
	Localization.apply_locale("uk")
	main.refresh()

func verify_top_strip(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.notices.assign([
		{"kind": "no_rewards"},
		{"kind": "event", "event_id": "temple", "choice_id": "leave",
			"cause": {"kind": "no_target"}, "values": {"hp_cost": 0, "corruption": 0}},
	])
	main.refresh()
	await tree.process_frame
	await tree.process_frame
	var strip: Control = hud.get_node("TopStrip")
	var phase: Rect2 = hud.get_node("TopStrip/PhaseStone").get_global_rect()
	var journal: Rect2 = hud.journal.button.get_global_rect()
	var notice: Rect2 = hud.notice_stone.get_global_rect()
	check.call(strip.get_global_rect().encloses(phase.merge(journal).merge(notice))
		and phase.end.x < journal.position.x and journal.end.x < notice.position.x
		and is_equal_approx(phase.position.y, journal.position.y)
		and hud.notice.get_visible_line_count() == hud.notice.get_line_count(),
		"Фаза, журнал і довге повідомлення вміщуються у верхньому ряду")
	run.notices.clear()
	main.refresh()
	await tree.process_frame

func verify_expanded_hand(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	var ids := ["dark_resolve", "empowered_defend", "guarded_step", "restrained_step", "step_back", "oath_strike", "forbidden_technique"]
	var oath: Button = hud.get_node("Oath")
	for count in [5, 6, 7]:
		run.battle.deck.hand.assign(ids.slice(0, count))
		main.refresh()
		await tree.process_frame
		var previous_end := oath.get_global_rect().end.x
		var fits: bool = hud.hand.get_child_count() == count
		for card: Button in hud.hand.get_children():
			var rect := card.get_global_rect()
			fits = fits and rect.position.x >= previous_end and rect.end.x < hud.actions.position.x
			previous_end = rect.end.x
		var uses_room: bool = previous_end > (935.0 if count > 5 else 934.0)
		check.call(fits and uses_room, "Рука використовує доступну ширину без перекриття · %d карт" % count)
	var card: Button = hud.hand.get_child(0)
	var source_scale := card.scale
	var next_position: Vector2 = hud.hand.get_child(1).global_position
	card.pressed.connect(func():
		var thrown: Button = hud.arena.staged[0]
		check.call(thrown.scale.is_equal_approx(source_scale), "Політ із семикарткової руки починається її масштабом")
	, CONNECT_ONE_SHOT)
	await click.call(card)
	check.call(run.battle.prepared == ["dark_resolve"] and hud.hand.get_child_count() == 6
		and hud.hand.get_child(0).global_position.is_equal_approx(next_position), "Підготовка не пересуває решту розширеної руки")
	await tree.create_timer(hud.arena.arrival_seconds + 0.07).timeout
	var staged: Button = hud.arena.staged[0]
	var standard_scale := (float(hud.arena.size.x) - 4.0 * 9.0) / (5.0 * staged.size.x)
	check.call(is_equal_approx(staged.scale.x, standard_scale), "Карта приземляється в масштабі звичайної п’ятикарткової руки")

func verify_decisions(main: Node, hud: Control, bounds: Rect2) -> void:
	var run: DungeonRun = main.run
	run.route[1] = {"kind":"event","id":"bone_altar","risky":false}
	run.next_room()
	run.hero.hp = 3
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	var event_rect: Rect2 = popup.panel.get_global_rect()
	var ratio := event_rect.get_area() / bounds.get_area()
	var sacrifice: Button = popup.event_choices.get_child(0)
	check.call(popup.visible and bounds.encloses(event_rect) and absf(ratio - 0.70) < 0.02
		and popup.heading.text == "Кістяний Вівтар" and not popup.event_description.text.is_empty()
		and popup.event_art.texture.resource_path.ends_with("/bone_altar.webp"), "Модальна подія має назву, опис і власне зображення")
	check.call(sacrifice.disabled and "Потрібно щонайменше 4 HP" in sacrifice.text and bounds.encloses(sacrifice.get_global_rect()),
		"UI Вівтаря показує справжню відмову з повним текстом")
	run.hero.hp = 32
	run.add_corruption(1)
	main.refresh()
	await tree.process_frame
	await click.call(popup.event_choices.get_child(0))
	await tree.process_frame
	var ineligible: Button = popup.target_grid.get_child(-1)
	check.call(run.phase == P.TARGET and popup.target_grid.get_child_count() == run.cards.size()
		and ineligible.disabled and ineligible.get_node("Name").text == "Скверна", "Звичайне видалення показує всю колоду і блокує Скверну")
	await verify_target_grid_layout(popup)
	await click.call(popup.back)
	check.call(run.phase == P.EVENT and run.hero.hp == 32, "Назад повертає попап події без оплати")

func verify_target_grid_layout(popup: Control) -> void:
	var panel: PanelContainer = popup.panel
	var grid: GridContainer = popup.target_grid
	var wide_columns := grid.columns
	var wide_bounds := grid.get_global_rect()
	var panel_center := panel.get_global_rect().get_center().x
	var scrollbar_width: float = popup.target_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	check.call(absf(wide_bounds.get_center().x - panel_center) <= scrollbar_width,
		"Сітка карт відцентрована у попапі з урахуванням смуги прокручування")
	var left := panel.offset_left
	var right := panel.offset_right
	var inset := panel.size.x * 0.15
	panel.offset_left += inset
	panel.offset_right -= inset
	await tree.process_frame
	await tree.process_frame
	var narrow_columns := grid.columns
	var fits: bool = grid.size.x <= popup.target_scroll.size.x
	panel.offset_left = left
	panel.offset_right = right
	await tree.process_frame
	await tree.process_frame
	check.call(narrow_columns < wide_columns and fits and grid.columns == wide_columns,
		"Кількість колонок зменшується у вузькому попапі й відновлюється після розширення")

func verify_diary(main: Node, hud: Control, bounds: Rect2) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.route[1] = {"kind":"event","id":"forgotten_diary","risky":false}
	run.route[2] = {"kind":"battle","id":"enemy_rotting_guard"}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	check.call(await modal_blocks_input(hud, run), "Щоденник блокує кліки, колесо й клавіатурний фокус фону")
	var before_read := run.cards.size()
	popup.event_choices.get_child(0).grab_focus()
	await press_key(hud.get_viewport(), KEY_ENTER)
	if run.phase != P.REWARD:
		check.call(false, "Читання Щоденника відкриває нагороди")
		return
	run.reward_ids.assign(["purified_vow","bitter_potion","forbidden_ritual"])
	run.add_corruption(6)
	main.refresh()
	await tree.process_frame
	var panel_bounds: Rect2 = popup.panel.get_global_rect()
	var display_fits := bounds.encloses(panel_bounds)
	for column: VBoxContainer in popup.rewards.get_children():
		for child: Control in column.get_children():
			display_fits = display_fits and panel_bounds.encloses(child.get_global_rect())
	var bitter: Label = popup.rewards.get_child(1).get_child(1)
	var diary_art := (popup as Control).get_node_or_null("%DiaryArt") as TextureRect
	check.call(shows_diary_art(diary_art) and panel_bounds.encloses(diary_art.get_global_rect())
		and not diary_art.get_global_rect().intersects(popup.rewards.get_global_rect()),
		"Після читання ілюстрація Щоденника вміщується поруч із нагородами")
	check.call(run.phase == P.REWARD and popup.visible and not hud.choice_panel.visible and display_fits
		and popup.heading.text == "Забутий Щоденник" and "Скверна +1" in popup.reward_hint.text
		and "0 HP" in bitter.text and run.cards.size() == before_read + 7,
		"Читання одразу відкриває три нагороди у попапі та застосовує ціну один раз")
	check.call(await modal_blocks_input(hud, run), "Вибір нагороди Щоденника лишається модальним")
	var before := run.reward_ids.duplicate()
	var deck := run.cards.duplicate()
	var rng_state := run.rng.state
	await click.call(popup.rewards.get_child(0).get_child(0))
	check.call(await modal_blocks_input(hud, run), "Вибір карти після нагороди Щоденника лишається модальним")
	await tree.process_frame
	var last: Button = popup.target_grid.get_child(-1)
	popup.target_scroll.ensure_control_visible(last)
	await tree.process_frame
	var clipped: Rect2 = popup.target_scroll.get_global_rect()
	check.call(run.phase == P.TARGET and popup.heading.text == "Забутий Щоденник"
		and "Очищений Обіт" in popup.target_hint.text and clipped.encloses(last.get_global_rect())
		and bounds.encloses(popup.confirm.get_global_rect()) and popup.confirm.disabled
		and last.get_node("Picture").texture != null, "Сітка повноцінних карт прокручується до останньої карти")
	await click.call(last)
	check.call(not popup.confirm.disabled and last.button_pressed and last.modulate != Color.WHITE,
		"Обрана карта підсвічена, підтвердження доступне")
	await click.call(popup.back)
	check.call(run.phase == P.REWARD and popup.visible and run.reward_ids == before and run.hero.hp == 32
		and run.cards == deck and run.rng.state == rng_state and hud.get_viewport().gui_get_focus_owner() == popup
		and shows_diary_art(diary_art), "Назад відновлює ілюстрацію й фокус та зберігає нагороди, HP, колоду й RNG")
	await click.call(popup.rewards.get_child(0).get_child(0))
	await click.call(popup.target_grid.get_child(0))
	await click.call(popup.confirm)
	check.call(run.phase == P.ROLL_INTENT and run.room == 2 and not popup.visible
		and run.hero.hp == 29 and run.cards.size() == deck.size() - 1
		and hud.focus_behavior_recursive == hud.scene_focus_behavior and hud.mouse_behavior_recursive == hud.scene_mouse_behavior,
		"Підтвердження оплачується один раз, відкриває наступну кімнату й повертає ввід")

func verify_forced_diary(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.start(19, "hardcore")
	run.route[1] = {"kind":"event","id":"forgotten_diary","risky":true}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	var diary_art := (popup as Control).get_node_or_null("%DiaryArt") as TextureRect
	check.call(shows_diary_art(diary_art), "Примусове читання одразу показує ілюстрацію Щоденника")
	check.call(run.phase == P.REWARD and popup.visible and not hud.choice_panel.visible
		and "Прочитати обов’язково" in popup.reward_hint.text and "Скверна +2" in popup.reward_hint.text
		and hud.get_viewport().gui_get_focus_owner() == popup,
		"Примусове читання відкриває модальні нагороди без фокуса на карті")

func shows_diary_art(art: TextureRect) -> bool:
	return art != null and art.is_visible_in_tree() and art.texture != null and art.texture.resource_path == DIARY_ART

func verify_battle_rewards(main: Node, hud: Control, bounds: Rect2) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.route[1] = {"kind":"battle", "id":"enemy_rotting_guard"}
	run.face = 1
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	main.refresh()
	await click.call(hud.journal.button)
	check.call(hud.journal.panel.visible, "Журнал відкривається під час бою")
	run.battle.hp = 1
	run.battle.deck.hand.assign(["strike"])
	run.command("card", 0, run.revision)
	run.command("end", null, run.revision)
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	var panel: Rect2 = popup.panel.get_global_rect()
	var diary_art := (popup as Control).get_node_or_null("%DiaryArt") as TextureRect
	check.call(diary_art == null or not diary_art.is_visible_in_tree(), "Післябойові нагороди не показують ілюстрацію Щоденника")
	check.call(run.phase == P.REWARD and run.reward_source == "battle" and popup.visible
		and popup.heading.text == "Нагорода" and "Бій виграно" in popup.reward_hint.text
		and bounds.encloses(panel) and absf(panel.get_area() / bounds.get_area() - 0.70) < 0.02
		and not hud.choice_panel.visible and not hud.battle_actions.visible and not hud.journal.panel.visible,
		"Перемога відкриває великий попап нагород із заблокованим бойовим HUD")
	if run.phase != P.REWARD or not popup.visible:
		return
	var revision := run.revision
	var viewport := hud.get_viewport()
	var initial_focus := viewport.gui_get_focus_owner()
	await press_key(viewport, KEY_ENTER)
	check.call(initial_focus == popup and run.phase == P.REWARD and run.revision == revision,
		"Початковий Enter у попапі не обирає нагороду")
	check.call(await modal_blocks_input(hud, run), "Післябойові нагороди блокують фоновий ввід")
	run.hero.hp = run.hero.hp_max
	await verify_reward_art(main, popup)
	run.reward_ids.assign(["purified_vow", "purification_scroll", "restrained_step"])
	main.refresh()
	await tree.process_frame
	var offers := run.reward_ids.duplicate()
	var deck := run.cards.duplicate()
	var hp := run.hero.hp
	await press_key(viewport, KEY_TAB)
	check.call(viewport.gui_get_focus_owner() == popup.rewards.get_child(0).get_child(0),
		"Tab переводить фокус із рамки попапа на першу нагороду")
	await press_key(viewport, KEY_ENTER)
	check.call(run.phase == P.TARGET and popup.visible and "Очищений Обіт" == popup.heading.text,
		"Післябойова нагорода відкриває вибір карти в тому самому попапі")
	await click.call(popup.back)
	check.call(run.phase == P.REWARD and popup.visible and popup.heading.text == "Нагорода"
		and run.reward_ids == offers and run.cards == deck and run.hero.hp == hp,
		"Назад повертає ті самі післябойові нагороди без витрати HP")
	await click.call(popup.rewards.get_child(2).get_child(0))
	check.call(run.room == 1 and run.phase == P.ROLL_INTENT and not popup.visible and "restrained_step" in run.cards,
		"Вибрана післябойова нагорода додається до колоди й відкриває наступну кімнату")

func verify_shortage(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.route[1] = {"kind":"event", "id":"temple", "risky":false}
	run.route[2] = {"kind":"battle", "id":"enemy_rotting_guard"}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	check.call(await modal_blocks_input(hud, run), "Попап блокує кліки й фокус перед вибором очищення")
	await click.call(popup.event_choices.get_child(0))
	check.call(run.phase == P.TARGET and popup.shortage_hint.visible and not popup.target_scroll.visible
		and "Можна видалити — 0" in popup.shortage_hint.text and "3 HP" in popup.target_hint.text
		and not popup.confirm.disabled, "При нестачі видно фактичне очищення й ціну")
	check.call(await modal_blocks_input(hud, run), "Підтвердження нестачі Скверни блокує фон")
	await click.call(popup.back)
	check.call(run.phase == P.EVENT and run.hero.hp == 32, "Скасування підтвердження не бере HP")

func modal_blocks_input(hud: Control, run: DungeonRun) -> bool:
	var popup: Control = hud.decision_popup
	var behind := Button.new()
	behind.text = "Фоновий ввід"
	hud.add_child(behind)
	hud.move_child(behind, popup.get_index() - 1)
	behind.position = Vector2(9, 8)
	behind.size = Vector2(140, 36)
	var presses: Array[int] = []
	behind.pressed.connect(func(): presses.append(1))
	var version := run.revision
	var phase := run.phase
	var room := run.room
	var background_inactive := behind.get_focus_mode_with_override() == Control.FOCUS_NONE
	await click.call(behind)
	var viewport := hud.get_viewport()
	var wheel := InputEventMouseButton.new()
	wheel.position = behind.get_global_rect().get_center()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for down in [true, false]:
		wheel.pressed = down
		viewport.push_input(wheel, true)
	var focus_stayed := true
	for key in [KEY_TAB, KEY_TAB, KEY_TAB, KEY_ESCAPE]:
		await press_key(viewport, key)
		var focus := viewport.gui_get_focus_owner()
		focus_stayed = focus_stayed and (focus == popup or (focus != null and popup.is_ancestor_of(focus)))
	await press_key(viewport, KEY_TAB, true)
	var focus := viewport.gui_get_focus_owner()
	focus_stayed = focus_stayed and (focus == popup or (focus != null and popup.is_ancestor_of(focus)))
	var blocked := background_inactive and presses.is_empty() and focus_stayed and popup.visible
	blocked = blocked and version == run.revision and phase == run.phase and room == run.room
	behind.queue_free()
	return blocked

func press_key(viewport: Viewport, code: Key, shift := false) -> void:
	for down in [true, false]:
		var input := InputEventKey.new()
		input.keycode = code
		input.shift_pressed = shift
		input.pressed = down
		viewport.push_input(input, true)
	await tree.process_frame

func move_pointer(viewport: Viewport, position: Vector2) -> void:
	var input := InputEventMouseMotion.new()
	input.position = position
	viewport.push_input(input, true)
	await tree.process_frame

func verify_reward_art(main: Node, panel: Control) -> void:
	var run: DungeonRun = main.run
	var groups := [
		["empowered_defend", "restrained_step", "step_back"],
		["blade", "oath_strike", "forbidden_technique"],
		["rest", "bitter_potion", "dark_resolve"],
		["purified_vow", "purification_scroll", "forbidden_ritual"],
		["endurance_mark", "hollow_gaze"],
	]
	for group: Array in groups:
		run.reward_ids.assign(group)
		main.refresh()
		await tree.process_frame
		check.call(panel.visible and panel.rewards.get_child_count() == group.size(),
			"Кількість карт у післябойовій пропозиції · " + group[0])
		for index in mini(panel.rewards.get_child_count(), group.size()):
			var id: String = group[index]
			var column: VBoxContainer = panel.rewards.get_child(index)
			var picture: TextureRect = column.get_child(0).get_node("Picture")
			var expected_id := "empowered_strike" if id == "blade" else id
			var expected_path := "res://game/assets/art/catacombs/overgrown/%s.webp" % expected_id
			check.call(picture.texture != null and picture.texture.resource_path == expected_path,
				"Текстура нагороди · " + id)
			if id in ["rest", "bitter_potion"]:
				var summary: Label = column.get_child(1)
				check.call("0 HP" in summary.text, "Нуль лікування при 32 HP · " + id)
			elif id == "dark_resolve":
				verify_draw_caption(column.get_child(0))

func verify_draw_caption(card: Control) -> void:
	var footer: Control = card.get_node("Footer")
	var effects: Control = footer.get_node("Effects")
	var draw_cell: Control = effects.get_child(0)
	var draw_label: Label = draw_cell.get_node("Content/Caption")
	var blight_label: Label = effects.get_child(1).get_node("Content/Caption")
	var draw_icon: TextureRect = draw_cell.get_node("Content/Metric/Icon")
	var draw_bounds := draw_label.get_global_rect()
	var blight_bounds := blight_label.get_global_rect()
	check.call(draw_icon.visible and draw_icon.texture != null and draw_label.text == "наст. хід"
		and blight_label.text == "зараз" and footer.get_global_rect().encloses(draw_bounds.merge(blight_bounds))
		and not draw_bounds.intersects(blight_bounds), "Підписи добору карт і Скверни не накладаються")
