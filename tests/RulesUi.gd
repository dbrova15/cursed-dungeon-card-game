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
	var confirm: Button = hud.mulligan_confirm
	check.call(confirm.disabled and hud.mulligan_caption.text == "Замінити 1\n−2 HP" and "щонайменше 1 HP" in hud.info.text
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
	await verify_temple_cleansing(main, hud, bounds)
	await verify_ritual_preview(main, hud, bounds)
	await verify_battle_hud(main, hud)
	await verify_bone_priest(main, hud)
	await verify_status_forecast(main, hud, bounds)
	await verify_intent_markers(main, hud)
	await verify_paid_removal(main, hud)
	await verify_corridor(main, hud)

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
	var intent: Control = hud.intent_card
	var orb := hud.hero_vitals.get_node("Orb") as Control
	check.call(foe.text == "Падший Послушник" and foe.get_line_count() == 2
		and foe.get_visible_line_count() == 2 and portrait.encloses(foe.get_global_rect())
		and portrait.end.y < health.position.y and health.encloses(health_label.get_global_rect()),
		"Довге ім’я повністю вміщується над окремою шкалою HP")
	check.call(health.end.y < intent.get_global_rect().position.y
		and orb.is_visible_in_tree() and intent.get_global_rect().end.y < orb.get_global_rect().position.y
		and orb.get_global_rect().end.y < hud.battle_actions.end_turn_button.get_global_rect().position.y
		and not hud.hero_vitals.blight_label.is_visible_in_tree(),
		"Куля HP відділена від наміру й кінця ходу, Скверна лишається у верхній планці")
	var status_metrics: Control = hud.hero_statuses.get_node("Content/Row/Metrics")
	var sign: Control = hud.hero_effects.get_node("Content/First").get_child(0)
	await move_pointer(hud.get_viewport(), sign.get_global_rect().get_center())
	var sign_hovered := hud.get_viewport().gui_get_hovered_control() == sign
	await move_pointer(hud.get_viewport(), Vector2(1060, 430))
	check.call(sign_hovered and hud.get_viewport().gui_get_hovered_control() != sign
		and "Знак Витримки" in sign.tooltip_text and "на 2" in sign.tooltip_text,
		"Знак Витримки має власну підказку при наведенні в комірці ефектів героя")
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
	var orb_rect := orb.get_global_rect()
	var axis_x := orb_rect.get_center().x
	var intent_rect := intent.get_global_rect()
	check.call(finish_rect.size == Vector2(101, 101) and escape_rect.size == Vector2(56, 56)
		and viewport.encloses(finish_rect) and viewport.encloses(escape_rect)
		and viewport.encloses(orb_rect) and viewport.encloses(intent_rect)
		and is_equal_approx(orb_rect.end.x, portrait.end.x)
		and is_equal_approx(intent_rect.get_center().x, axis_x)
		and is_equal_approx(finish_rect.get_center().x, axis_x)
		and escape_rect.end.x < finish_rect.position.x
		and is_equal_approx(escape_rect.end.y, finish_rect.end.y),
		"Карта наміру, куля HP і кінець ходу на осі біля правого краю портрета, втеча ліворуч")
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
	check.call(hud.hero_vitals.health_label.text == "HP\n32/32"
		and status_metrics.get_children().all(func(cell: Control): return cell.get_node("Content/Caption").text != "HP"),
		"Повне здоров’я показано лише в кулі")
	run.hero.hp = 12
	main.refresh()
	await tree.process_frame
	check.call(hud.hero_vitals.health_label.text == "HP\n12/32"
		and is_equal_approx(hud.hero_vitals.vitality_material.get_shader_parameter("fill_ratio"), 0.375),
		"Число HP й заливка кулі оновлюються разом")
	await click.call(escape)
	check.call(run.phase == P.ESCAPE, "Кнопка з піктограмою відкриває штатне підтвердження втечі")
	var escape_panel: Control = hud.choice_panel
	var description: Label = hud.choice_panel.description
	var stay: Button = hud.choice_panel.choices.get_child(0)
	var flee: Button = hud.choice_panel.choices.get_child(1)
	var panel_bounds := escape_panel.get_global_rect()
	check.call(escape_panel.visible and panel_bounds.size.x <= 432.0
		and panel_bounds.get_center().is_equal_approx(viewport.get_center())
		and panel_bounds.encloses(description.get_global_rect()) and panel_bounds.encloses(flee.get_global_rect())
		and stay.get_global_rect().end.x < flee.get_global_rect().position.x
		and description.text == Localization.text("hud.escape_cost", {"count": run.escape_price()})
		and description.get_visible_line_count() == description.get_line_count()
		and not hud.get_node("MessageStone").visible and hud.info.text.is_empty(),
		"Ціна втечі й дві кнопки вміщуються в одній компактній панелі")
	await click.call(stay)
	check.call(run.phase == P.PLAY and escape.is_visible_in_tree() and finish.is_visible_in_tree(),
		"Після скасування втечі доступні обидві бойові кнопки")
	run.encounter("enemy_bone_priest")
	run.finish_roll(run.roll_id)
	await verify_top_strip(main, hud)
	run.command("keep", [], run.revision)
	main.refresh()
	await tree.process_frame
	check.call(not escape.is_visible_in_tree() and finish.is_visible_in_tree()
		and is_equal_approx(finish.get_global_rect().get_center().x, axis_x),
		"Кінець ходу залишається під кулею HP у бою без можливості втечі")

func verify_status_forecast(main: Node, hud: Control, bounds: Rect2) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.modifiers = {"energy_first": 1, "energy_second": 1, "sources": [
		{"id": "oath_hall", "energy_first": 1, "energy_second": 1},
	]}
	run.encounter("enemy_rotting_guard")
	run.face = 3
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	if hud.journal.panel.visible:
		hud.journal.toggle_history()
	var battle := run.battle
	battle.deck.hand.assign(["strike", "lunge", "dark_resolve", "vow"])
	main.refresh()
	await tree.process_frame
	var symbols: Control = hud.intent_card.get_node("Footer/IntentSymbols")
	check.call(battle.block == 0 and symbols.visible and symbols.metrics.size() == 2
		and symbols.metrics[1].icon == "block" and symbols.metrics[1].value == str(int(battle.intent.block))
		and symbols.metrics[1].tags == ["arrow"] and symbols.markers_beside_values()
		and "після виконання" in hud.enemy_statuses.tooltip_text and "Активний" not in hud.enemy_statuses.tooltip_text,
		"Прикритий удар відділяє запланований блок піктограмою та підказкою")
	var one_status_height: float = hud.enemy_statuses.size.y
	battle.block = 4
	run.command("card", 0, run.revision)
	main.refresh()
	await tree.process_frame
	var strike: Button = hud.arena.staged[0]
	var strike_forecast: Label = strike.get_node("Forecast/Metrics/Damage")
	check.call(strike_forecast.text == "→ 2 HP" and "4 поглинуто блоком" in strike.tooltip_text,
		"Удар на 6 проти 4 блоку прогнозує втрату 2 HP")
	battle.block = 6
	main.refresh()
	await tree.process_frame
	check.call(hud.arena.staged[0].get_node("Forecast/Metrics/Damage").text == "→ 0 HP", "Повний блок прогнозує втрату 0 HP")
	battle.block = 2
	run.command("card", 0, run.revision)
	main.refresh()
	await tree.process_frame
	var enemy_metrics: Control = hud.enemy_statuses.get_node("Content/Row/Metrics")
	var active_block: Rect2 = enemy_metrics.get_child(0).get_global_rect()
	var planned_block: Rect2 = enemy_metrics.get_child(1).get_global_rect()
	var portrait: Rect2 = hud.get_node("EnemyNiche").get_global_rect()
	var status_column: Rect2 = hud.enemy_statuses.get_global_rect()
	check.call(active_block.end.y <= planned_block.position.y and status_column.encloses(planned_block)
		and status_column.end.x < portrait.position.x and status_column.position.y < portrait.end.y
		and status_column.size.y > one_status_height,
		"Статуси ворога стають у колонку ліворуч від портрета й розширюються донизу")
	var lunge: Button = hud.arena.staged[1]
	var footer: Control = lunge.get_node("Footer/Effects")
	check.call(lunge.get_node("Forecast/Metrics/Damage").text == "→ 4 HP" and footer.get_child(1).get_node("Content/Metric/Value").text == "+4"
		and "4 шкоди" in lunge.tooltip_text, "Прогноз підготовленої карти окремий від базових ефектів")
	var badge: Control = lunge.get_node("Forecast")
	var card_bounds := lunge.get_global_rect()
	var badge_bounds := badge.get_global_rect()
	check.call(badge_bounds.position.y > card_bounds.end.y
		and is_equal_approx(badge_bounds.get_center().x, card_bounds.get_center().x)
		and badge_bounds.end.y < hud.card_summary.get_global_rect().position.y
		and badge.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Позначка під картою не зачіпає підсумок і не перехоплює ввід")
	run.command("undo", 0, run.revision)
	main.refresh()
	await tree.process_frame
	lunge = hud.arena.staged[0]
	check.call(lunge.get_node("Forecast/Metrics/Damage").text == "→ 6 HP" and "2 поглинуто блоком" in lunge.tooltip_text
		and "6 втрачено HP" in lunge.tooltip_text, "Повернення карти одразу оновлює результат Випаду")
	run.command("card", 0, run.revision)
	run.command("card", 0, run.revision)
	main.refresh()
	await tree.process_frame
	lunge = hud.arena.staged[0]
	var summary: Button = hud.card_summary
	check.call("Підготовлена Обітниця" in summary.tooltip_text
		and "Темна Рішучість" in summary.tooltip_text and "Зал Присяг" not in summary.tooltip_text
		and "Зал Присяг" in hud.hero_effects.tooltip_text and "Темна Рішучість" not in hud.hero_effects.tooltip_text,
		"Карткові бонуси лишаються в підсумку, енергія події лишається в ефектах героя")
	var forecast_bounds := summary.get_global_rect()
	var hero_status_bounds: Rect2 = hud.hero_statuses.get_global_rect()
	var header: Rect2 = hud.get_node("TopStrip").get_global_rect()
	var message_bounds: Rect2 = hud.message_stone.get_global_rect()
	var arena_bounds: Rect2 = hud.arena.get_global_rect()
	var hand_bounds: Rect2 = hud.hand.get_global_rect()
	check.call(summary.visible and bounds.encloses(forecast_bounds)
		and message_bounds.end.y < arena_bounds.position.y
		and is_equal_approx(message_bounds.get_center().x, arena_bounds.get_center().x)
		and arena_bounds.end.y < forecast_bounds.position.y and forecast_bounds.end.y < hand_bounds.position.y
		and header.encloses(hero_status_bounds)
		and header.end.y < hud.enemy_statuses.get_global_rect().position.y,
		"Підказка над ареною, прогноз між ареною та рукою, статуси героя у верхній планці")
	check.call(status_contents_fit(summary) and status_contents_fit(hud.hero_statuses),
		"Піктограми, значення й підписи вміщуються у прогноз і верхню планку")
	var previous_focus := hud.get_viewport().gui_get_focus_owner()
	await click.call(summary)
	check.call(hud.navigation.details.visible and hud.navigation.description.text == summary.tooltip_text
		and hud.get_viewport().gui_get_focus_owner() == previous_focus,
		"Клік показує повний прогноз і зберігає поточний фокус")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check.call("Dark Resolve" in hud.navigation.description.text and "HP lost" in lunge.tooltip_text,
		"Зміна мови оновлює вже відкритий прогноз і підказку карти")
	Localization.apply_locale("uk")
	hud.relocalize_battle()
	var two_row_height: float = hud.turn_forecast.size.y
	battle.hp = 1
	main.refresh()
	await tree.process_frame
	await tree.process_frame
	check.call(summary.visible and hud.arena.staged[0].get_node("Forecast").visible
		and hud.arena.staged[0].get_node("Forecast/Metrics/Damage").text == "→ 1 HP",
		"Прогноз добивання показує втрату останнього 1 HP")
	check.call("Зал Присяг" not in hud.hero_effects.tooltip_text and "Темна Рішучість" not in summary.tooltip_text
		and not hud.next_turn_preview.visible and not hud.next_turn_preview.get_node("Divider").is_visible_in_tree()
		and hud.turn_forecast.visible and hud.turn_forecast.size.y < two_row_height,
		"Перед добиванням підсумок і ефекти не обіцяють наступний хід")
	run.command("end", null, run.revision)
	main.refresh()
	hud.show_turn_result(run, battle)
	check.call(hud.journal.active_summary.enemy_block_gained > 0
		and not hud.journal.get_node("Floats/EnemyBlockGained").visible and not hud.enemy_statuses.visible,
		"Збережено отриманий блок, після добивання напис і статуси ворога приховано")
	hud.journal.update_history()
	var final_details: Label = hud.journal.panel.rows.get_child(-1).get_node("Detail/Body")
	check.call("Бонус енергії від події «Зал Присяг» завершився" in final_details.text
		and "Випад — +4 шкоди" in final_details.text,
		"Журнал записує завершення бонусу і фактичну умовну шкоду")

func status_contents_fit(view: Control) -> bool:
	var frame_inset := 0.0 if view.theme_type_variation == &"TopBarAction" else 2.0
	var inner_bounds := view.get_global_rect().grow(-frame_inset)
	for cell in view.get_node("Content/Row/Metrics").get_children():
		for path in ["Content/Metric/Icon", "Content/Metric/Icon/Marker", "Content/Metric/Value", "Content/Caption"]:
			var item: Control = cell.get_node(path)
			if item.is_visible_in_tree() and not inner_bounds.encloses(item.get_global_rect()):
				return false
	return true

func verify_intent_markers(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	for face in [1, 5]:
		run.start(19)
		run.encounter("enemy_catacomb_whisper")
		run.face = face
		run.finish_roll(run.roll_id)
		main.refresh()
		var symbols: Control = hud.intent_card.get_node("Footer/IntentSymbols")
		var protection := Localization.text("status.whisper")
		if run.battle.intent_slot == 0:
			check.call(symbols.visible and symbols.metrics == [
				{"icon": "damage", "value": "6", "target": "", "tags": []},
			] and protection in hud.intent_card.tooltip_text and protection in hud.enemy_statuses.tooltip_text,
				"Заражений шепіт показує лише шкоду, а підказки пояснюють активний захист")
			continue
		var wave_damage := EnemyIntent.damage_text(run.battle.announced_response())
		check.call(symbols.visible and symbols.metrics == [
			{"icon": "damage", "value": wave_damage, "target": "", "tags": []},
			{"icon": "corruption", "value": "+1", "target": "hero", "tags": ["crack"]},
		] and protection in hud.intent_card.tooltip_text and protection in hud.enemy_statuses.tooltip_text,
			"Хвиля гниття показує +1 при пробитті, коли захист готовий")
	run.encounter("enemy_fallen_acolyte")
	run.face = 5
	run.finish_roll(run.roll_id)
	main.refresh()
	check.call("попередньому ході" not in hud.intent_card.tooltip_text, "Перший намір Послушника не має посилення")
	run.battle.end_turn()
	run.battle.begin_turn(2)
	main.refresh()
	check.call("з 11 до 15" in hud.intent_card.tooltip_text and "не атакував" in hud.enemy_statuses.tooltip_text,
		"Посилений намір Послушника показує зміну шкоди та причину")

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
		and hud.enemy_phase_stone.get_global_rect().encloses(hud.enemy_phase.get_global_rect())
		and not hud.message_stone.get_global_rect().intersects(hud.enemy_phase.get_global_rect())
		and hud.enemy_phase.get_visible_line_count() == hud.enemy_phase.get_line_count()
		and hud.enemy_phase.text == "I · Служитель Гнилого Бога"
		and "Воля Гнилого Бога" in hud.enemy_phase.tooltip_text,
		"HUD Жерця показує успадкований портрет, лор, фазу I та пасивну здібність")
	battle.hp = 1
	battle.prepared.assign(["strike", "strike"])
	battle.player.block = 14
	main.refresh()
	var forecast_heading: Label = hud.card_summary.get_node("Content/Row/Heading")
	check.call("Ворог 1 → %d HP" % int(battle.enemy.get("hp_after_seal", 1)) in forecast_heading.text
		and hud.next_turn_preview.visible,
		"Прогноз зламу печаті показує здоров’я другої фази перед підтвердженням")
	run.command("end", null, run.revision)
	run.face = 5
	run.finish_roll(run.roll_id)
	main.refresh()
	hud.journal.toggle_history()
	var seal_details: Label = hud.journal.panel.rows.get_child(-1).get_node("Detail/Body")
	check.call(hud.enemy_phase.text == "II · Одержимий" and "18" in hud.intent_card.tooltip_text
		and "вичерпана" in hud.enemy_phase.tooltip_text and "Гнів Гнилого Бога" in seal_details.text
		and "переходить у фазу Одержимого" in seal_details.text
		and picture.texture.resource_path == CatacombArt.ART_PATH % art_ids[2],
		"Перехід Жерця оновлює фазу, показує намір на 18 і зберігає попередню дію в журналі")
	run.hero.hp = 32
	battle.prepared.assign(["strike"])
	run.command("end", null, run.revision)
	await verify_bone_priest_ending(main, hud)

func verify_bone_priest_ending(main: Node, hud: Control) -> void:
	var heading: Label = hud.ending_heading
	var story: Label = hud.ending_story
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		main.refresh()
		await tree.process_frame
		await tree.process_frame
		var bounds: Rect2 = hud.demo_ending.get_global_rect()
		var center := hud.get_viewport().get_visible_rect().get_center()
		check.call(hud.demo_ending.visible and hud.ending_result.text == Localization.text("phase.won")
			and heading.text == Localization.text("ending.title") and not hud.message_stone.visible
			and story.text == Localization.text("ending.story") and story.get_line_count() == story.get_visible_line_count()
			and bounds.get_center().distance_to(center) <= 1.0 and bounds.encloses(story.get_global_rect())
			and bounds.encloses(hud.ending_menu.get_global_rect()) and not hud.decision_popup.visible,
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
	var phase: Rect2 = hud.get_node("TopStrip/Content/PhaseStone").get_global_rect()
	var journal: Rect2 = hud.journal.button.get_global_rect()
	var message: Control = hud.message_stone
	var message_bounds := message.get_global_rect()
	var menu: Rect2 = hud.pause_slot.get_global_rect()
	var metrics: Control = hud.hero_statuses.get_node("Content/Row/Metrics")
	var slot_width := phase.size.x
	var effects: Rect2 = hud.hero_effects.get_global_rect()
	check.call(strip.get_global_rect().encloses(phase.merge(journal).merge(menu))
		and phase.end.x <= effects.position.x and effects.end.x <= journal.position.x and journal.end.x <= menu.position.x
		and effects.size.x > 3 * slot_width
		and absf(journal.size.x - slot_width) <= 1.0 and absf(menu.size.x - slot_width) <= 1.0
		and metrics.get_children().all(func(cell: Control): return absf(cell.size.x - slot_width) <= 1.0)
		and hud.journal.button.text.is_empty() and hud.journal.button.icon != null,
		"Верхня планка має широку секцію ефектів і рівні сусідні секції")
	check.call(message.is_visible_in_tree() and strip.get_global_rect().end.y < message_bounds.position.y
		and message_bounds.end.y < hud.arena.get_global_rect().position.y
		and hud.info.get_visible_line_count() == hud.info.get_line_count()
		and hud.info.text == Localization.text("notice.no_rewards"),
		"Сповіщення про відсутність нагород вміщується у спільній рамці й не дублює подію")
	run.notices.clear()
	main.refresh()
	await tree.process_frame
	var prompt := Localization.text("hud.turn")
	match run.phase:
		P.ROLL_INTENT:
			prompt = Localization.text("hud.rolling")
		P.MULLIGAN:
			prompt = Localization.quantity("hud.mulligan_hint", run.battle.mulligan_free, {"hp": run.battle.mulligan_hp_cost})
	check.call(message.is_visible_in_tree() and message.get_global_rect().is_equal_approx(message_bounds)
		and hud.info.text == prompt,
		"Після сповіщення повертається актуальна підказка без зсуву")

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
	var sacrifice_outcome: Label = sacrifice.get_node("%Outcome")
	var pass_outcome: Label = popup.event_choices.get_child(1).get_node("%Outcome")
	check.call(sacrifice.disabled and "−3 HP · Видалити 1 звичайну карту" in sacrifice_outcome.text
		and "Потрібно щонайменше 4 HP" in sacrifice_outcome.text
		and sacrifice_outcome.get_visible_line_count() == sacrifice_outcome.get_line_count()
		and sacrifice.get_global_rect().encloses(sacrifice_outcome.get_global_rect())
		and pass_outcome.text == "Скверна +1",
		"Ціна, наслідок і причина відмови Вівтаря лишаються поруч з діями")
	run.hero.hp = 32
	run.add_corruption(1)
	main.refresh()
	await tree.process_frame
	await click.call(popup.event_choices.get_child(0))
	await tree.process_frame
	var ineligible: Button = popup.target_grid.get_child(-1)
	check.call(run.phase == P.TARGET and popup.target_grid.get_child_count() == run.cards.size()
		and ineligible.disabled and ineligible.get_node("Name").text == "Скверна", "Звичайне видалення показує всю колоду і блокує Скверну")
	check.call(popup.confirm.disabled and popup.confirm.text == "Видалити обране · −3 HP"
		and popup.back.text == "Назад · Без витрат" and "Оберіть 1 звичайну карту" in popup.target_hint.text,
		"У виборі карти видно ціну підтвердження та безкоштовне повернення")
	await verify_target_grid_layout(popup)
	var deck := run.cards.duplicate()
	await click.call(popup.target_grid.get_child(0))
	check.call(not popup.confirm.disabled and run.cards == deck and run.hero.hp == 32,
		"Вибір підсвічує карту без негайної оплати")
	await click.call(popup.back)
	check.call(run.phase == P.EVENT and run.hero.hp == 32 and run.cards == deck, "Назад повертає попап події без оплати")

func verify_paid_removal(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.route[1] = {"kind": "event", "id": "bone_altar", "risky": false}
	run.route[2] = {"kind": "event", "id": "corridor", "risky": false}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup: Control = hud.decision_popup
	var deck := run.cards.duplicate()
	await click.call(popup.event_choices.get_child(0))
	await click.call(popup.target_grid.get_child(0))
	await click.call(popup.confirm)
	deck.remove_at(0)
	check.call(run.hero.hp == 29 and run.cards == deck, "Підтвердження видаляє вибрану карту та стягує показану ціну")

func verify_corridor(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.start(19, "easy")
	run.route[1] = {"kind": "event", "id": "corridor", "risky": false}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup: Control = hud.decision_popup
	var shortcut: Button = popup.event_choices.get_child(0)
	var shortcut_outcome: Label = shortcut.get_node("%Outcome")
	var detour: Button = popup.event_choices.get_child(1)
	var detour_outcome: Label = detour.get_node("%Outcome")
	check.call(popup.heading.text == "Темний Коридор" and shortcut_outcome.text.contains("Скверна +1")
		and shortcut_outcome.text.contains("Негайний бій") and shortcut_outcome.text.contains("+1 енергія")
		and shortcut.accessibility_description == shortcut_outcome.text
		and shortcut_outcome.get_visible_line_count() == shortcut_outcome.get_line_count()
		and shortcut.get_global_rect().encloses(shortcut_outcome.get_global_rect())
		and detour_outcome.text == "Без витрат · Без додаткового бою",
		"Короткий шлях показує Скверну, бій і енергію, а обхід показує відсутність витрат")
	var blight := run.cards.count("corruption")
	await click.call(shortcut)
	check.call(run.battle.enemy.id == run.reserve_enemy and run.cards.count("corruption") == blight + 1
		and run.battle.event_energy(1) == 1, "Короткий шлях застосовує всі заявлені наслідки")
	main.stop_audio()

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
	var diary_art: TextureRect = popup.diary_art
	var art_bounds := diary_art.get_global_rect()
	check.call(shows_diary_art(diary_art) and not popup.event_art.is_visible_in_tree(),
		"У вступі Щоденника видно постійну ілюстрацію")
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
	check.call(shows_diary_art(diary_art) and panel_bounds.encloses(diary_art.get_global_rect())
		and art_bounds.is_equal_approx(diary_art.get_global_rect()) and not art_bounds.intersects(popup.rewards.get_global_rect()),
		"Після читання ілюстрація лишається на місці поруч із нагородами")
	check.call(run.phase == P.REWARD and popup.visible and not hud.choice_panel.visible and display_fits
		and popup.heading.text == "Забутий Щоденник" and "Скверна +1" in popup.reward_hint.text
		and face_down_rewards(popup) and run.cards.size() == before_read + 7,
		"Читання одразу відкриває три закриті нагороди у попапі та застосовує ціну один раз")
	check.call(await modal_blocks_input(hud, run), "Вибір нагороди Щоденника лишається модальним")
	var before := run.reward_ids.duplicate()
	var deck := run.cards.duplicate()
	var rng_state := run.rng.state
	var card_bounds := reward_card_rects(popup)
	await click.call(popup.rewards.get_child(0).get_child(0))
	if not await wait_for_reward_result(popup):
		return
	await tree.process_frame
	check.call(art_bounds.is_equal_approx(diary_art.get_global_rect())
		and not art_bounds.intersects(popup.reward_description.get_global_rect()),
		"Після відкриття нагород ілюстрація зберігає місце й розмір поруч з описом")
	check.call(card_bounds == reward_card_rects(popup) and reward_description_fits(popup, card_bounds[0].position.y),
		"У Щоденнику опис і кнопка підтвердження не зсувають карти")
	check.call(run.phase == P.REWARD and revealed_rewards(popup, 0) and run.cards == deck
		and popup.reward_name.text == "Очищений Обіт" and popup.reward_ok.text == "Підтвердити нагороду",
		"Щоденник відкриває всі три карти й показує опис вибраної до підтвердження")
	await click.call(popup.reward_ok)
	check.call(await modal_blocks_input(hud, run), "Вибір карти після нагороди Щоденника лишається модальним")
	await tree.process_frame
	var last: Button = popup.target_grid.get_child(-1)
	popup.target_scroll.ensure_control_visible(last)
	await tree.process_frame
	var clipped: Rect2 = popup.target_scroll.get_global_rect()
	check.call(shows_diary_art(diary_art) and art_bounds.is_equal_approx(diary_art.get_global_rect())
		and not art_bounds.intersects(clipped), "Вибір карти для очищення зберігає нерухому ілюстрацію")
	check.call(run.phase == P.TARGET and popup.heading.text == "Забутий Щоденник"
		and "Очищений Обіт" in popup.target_hint.text and clipped.encloses(last.get_global_rect())
		and bounds.encloses(popup.confirm.get_global_rect()) and popup.confirm.disabled
		and last.get_node("Picture").texture != null, "Сітка повноцінних карт прокручується до останньої карти")
	await click.call(last)
	check.call(not popup.confirm.disabled and last.button_pressed and last.modulate != Color.WHITE,
		"Обрана карта підсвічена, підтвердження доступне")
	await click.call(popup.back)
	check.call(run.phase == P.REWARD and popup.visible and run.reward_ids == before and run.hero.hp == 32
		and run.cards == deck and run.rng.state == rng_state and popup.reward_ok.has_focus()
		and shows_diary_art(diary_art) and art_bounds.is_equal_approx(diary_art.get_global_rect()) and revealed_rewards(popup, 0),
		"Назад відновлює нагороди й вибір без зміни ілюстрації, HP, колоди й RNG")
	await click.call(popup.reward_ok)
	await click.call(popup.target_grid.get_child(0))
	await click.call(popup.confirm)
	check.call(run.phase == P.ROLL_INTENT and run.room == 2 and not popup.visible
		and run.hero.hp == 29 and run.cards.size() == deck.size() - 1
		and main.enemy_intro.visible and hud.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED,
		"Підтвердження оплачується один раз і показує ворога наступної кімнати")
	await click.call(main.enemy_intro.continue_button)
	check.call(not main.enemy_intro.visible and hud.focus_behavior_recursive == hud.scene_focus_behavior
		and hud.mouse_behavior_recursive == hud.scene_mouse_behavior, "До бою відновлює ввід після нагороди")

func verify_forced_diary(main: Node, hud: Control) -> void:
	var run: DungeonRun = main.run
	run.start(19, "hardcore")
	run.route[1] = {"kind":"event","id":"forgotten_diary","risky":true}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	var diary_art: TextureRect = popup.diary_art
	var art_bounds := diary_art.get_global_rect()
	check.call(run.phase == P.EVENT and shows_diary_art(diary_art)
		and popup.forced_event_ok.has_focus() and popup.event_choices.get_child_count() == 0
		and not popup.reward_body.visible and run.cards.count("corruption") == 0,
		"Примусовий Щоденник показує опис і чекає ОК, перш ніж додати Скверну й відкрити нагороди")
	await click.call(popup.forced_event_ok)
	await tree.process_frame
	check.call(shows_diary_art(diary_art) and art_bounds.is_equal_approx(diary_art.get_global_rect()),
		"Примусове читання зберігає розмір і місце ілюстрації")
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
		and bounds.encloses(panel) and panel.size.is_equal_approx(Vector2(616, 476))
		and panel.get_center().is_equal_approx(bounds.get_center())
		and not hud.choice_panel.visible and not hud.battle_actions.visible and not hud.journal.panel.visible
		and not hud.message_stone.visible,
		"Перемога відкриває компактний попап нагород по центру й блокує бойовий HUD")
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
	run.add_corruption(1)
	await verify_reward_art(main, popup)
	run.reward_ids.assign(["purified_vow", "purification_scroll", "restrained_step"])
	main.refresh()
	await tree.process_frame
	var offers := run.reward_ids.duplicate()
	var deck := run.cards.duplicate()
	var hp := run.hero.hp
	check.call(face_down_rewards(popup) and popup.reward_hint.text == "Бій виграно. Відкрийте одну карту."
		and not popup.reward_details.is_visible_in_tree() and not popup.reward_ok.is_visible_in_tree(),
		"До відкриття видно інструкцію та однакові сорочки без опису й підтвердження")
	await press_key(viewport, KEY_TAB)
	check.call(viewport.gui_get_focus_owner() == popup.rewards.get_child(0).get_child(0),
		"Tab переводить фокус із рамки попапа на першу нагороду")
	await press_key(viewport, KEY_ENTER)
	if not await wait_for_reward_result(popup):
		return
	check.call(run.phase == P.REWARD and revealed_rewards(popup, 0) and popup.reward_ok.has_focus()
		and popup.reward_name.text == "Очищений Обіт" and popup.reward_ok.text == "Підтвердити нагороду"
		and "−3 HP" in popup.reward_description.text and not popup.reward_hint.is_visible_in_tree()
		and run.cards == deck and run.hero.hp == hp and bounds.encloses(popup.reward_ok.get_global_rect()),
		"Відкрита нагорода показує назву, ефект і підтвердження без негайного списання HP")
	await press_key(viewport, KEY_ENTER)
	var target_panel: Rect2 = popup.panel.get_global_rect()
	check.call(run.phase == P.TARGET and popup.visible and "Очищений Обіт" == popup.heading.text
		and target_panel.size.x > panel.size.x and bounds.encloses(target_panel),
		"Вибір карти відновлює простору рамку після підтвердження нагороди")
	await click.call(popup.back)
	check.call(run.phase == P.REWARD and popup.visible and popup.heading.text == "Нагорода"
		and run.reward_ids == offers and run.cards == deck and run.hero.hp == hp and revealed_rewards(popup, 0),
		"Назад повертає ті самі відкриті післябойові нагороди зі збереженим вибором")
	await click.call(popup.rewards.get_child(2).get_child(0))
	check.call(run.phase == P.REWARD and revealed_rewards(popup, 0)
		and popup.reward_name.text == "Очищений Обіт", "Відкриті карти зберігають перший вибір")
	run.reward_ids.assign(["blade", "endurance_mark", "restrained_step"])
	main.refresh()
	await tree.process_frame
	check.call(face_down_rewards(popup), "Нова пропозиція починається із закритих карт")
	var card_bounds := reward_card_rects(popup)
	var gap: float = popup.rewards.get_theme_constant("separation")
	var row_center: float = (card_bounds.front().position.x + card_bounds.back().end.x) * 0.5
	check.call(is_equal_approx(card_bounds[1].position.x - card_bounds[0].end.x, gap)
		and absf(row_center - panel.get_center().x) <= 1.0, "Ряд сорочок має задані проміжки й стоїть по центру")
	var before_confirmation := run.revision
	await click.call(popup.rewards.get_child(2).get_child(0))
	if not await wait_for_reward_result(popup):
		return
	await tree.process_frame
	check.call(card_bounds == reward_card_rects(popup) and reward_description_fits(popup, card_bounds[0].position.y),
		"Після бою довгий опис Стриманого Кроку вміщується над нерухомим рядом")
	check.call(run.revision == before_confirmation and run.cards == deck and revealed_rewards(popup, 2)
		and popup.reward_name.text == "Стриманий Крок", "Карта ще не додана до підтвердження")
	await click.call(popup.reward_ok)
	check.call(run.room == 1 and run.phase == P.ROLL_INTENT and not popup.visible and "restrained_step" in run.cards,
		"Вибрана післябойова нагорода додається до колоди й відкриває наступну кімнату")
	await click.call(main.enemy_intro.continue_button)

func verify_temple_cleansing(main: Node, hud: Control, bounds: Rect2) -> void:
	var run: DungeonRun = main.run
	run.start(19)
	run.route[1] = {"kind":"event", "id":"temple", "risky":false}
	run.route[2] = {"kind":"battle", "id":"enemy_rotting_guard"}
	run.next_room()
	main.refresh()
	await tree.process_frame
	var popup = hud.decision_popup
	check.call(await modal_blocks_input(hud, run), "Модальна подія Храму блокує фоновий ввід")
	var pray: Button = popup.event_choices.get_child(0)
	var leave: Button = popup.event_choices.get_child(1)
	check.call(pray.disabled and "У колоді немає Скверни." in pray.text
		and leave.has_focus() and bounds.encloses(pray.get_global_rect()),
		"Храм показує причину блокування й залишає доступним прохід")
	await click.call(pray)
	check.call(run.phase == P.EVENT and run.hero.hp == 32 and not popup.footer.visible,
		"Клік по недоступній молитві не бере HP і не відкриває підтвердження")
	Localization.apply_locale("en")
	main.refresh()
	await tree.process_frame
	pray = popup.event_choices.get_child(0)
	check.call(pray.disabled and "There is no Blight in the deck." in pray.text
		and bounds.encloses(pray.get_global_rect()), "Причина блокування молитви англійською")
	run.cards.assign(["corruption"])
	main.refresh()
	await tree.process_frame
	pray = popup.event_choices.get_child(0)
	check.call(pray.disabled and "The last card in the deck cannot be removed." in pray.text,
		"Храм пояснює, чому остання Скверна недоступна")
	run.cards.append("strike")
	run.hero.hp = 3
	main.refresh()
	await tree.process_frame
	pray = popup.event_choices.get_child(0)
	check.call(pray.disabled and "Requires at least 4 HP." in pray.text,
		"Храм пояснює поріг HP для молитви")
	Localization.apply_locale("uk")

func verify_ritual_preview(main: Node, hud: Control, bounds: Rect2) -> void:
	var run: DungeonRun = main.run
	var popup = hud.decision_popup
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		for count in [1, 2]:
			run.start(19, "hardcore")
			run.route[1] = {"kind":"battle", "id":"enemy_rotting_guard"}
			run.hero.hp = 5
			run.add_corruption(count)
			run.phase = P.REWARD
			run.reward_source = "battle"
			run.reward_ids.assign(["forbidden_ritual", "rest", "blade"])
			main.refresh()
			await tree.process_frame
			await click.call(popup.rewards.get_child(0).get_child(0))
			if not await wait_for_reward_result(popup):
				Localization.apply_locale("uk")
				return
			var expected: String = {
				"uk": ["Видалити 1 карту Скверни", "Видалити 2 карти Скверни"],
				"en": ["Remove 1 Blight card", "Remove 2 Blight cards"],
			}[locale][count - 1]
			check.call(run.phase == P.REWARD and run.hero.hp == 5 and run.cards.count("corruption") == count
				and "−4 HP" in popup.reward_description.text and expected in popup.reward_description.text
				and bounds.encloses(popup.reward_description.get_global_rect()) and not popup.footer.visible,
				"До ОК Ритуал показує точний ефект і ціну · %s · %d" % [locale, count])
			var opened: Control = popup.rewards.get_child(0).get_child(0)
			var caption := "з колоди" if locale == "uk" else "from deck"
			check.call(reward_marks_match(opened, [["−4", ""], ["−%d" % count, caption]]),
				"Відкритий Ритуал показує ціну й фактичну кількість карт Скверни · %s · %d" % [locale, count])
			await click.call(popup.reward_ok)
			check.call(run.phase == P.ROLL_INTENT and run.hero.hp == 1 and "corruption" not in run.cards
				and not popup.visible, "Ритуал застосовується після ОК без додаткового вікна · %s · %d" % [locale, count])
			var outcome := RunText.notices(run.notices)
			await click.call(main.enemy_intro.continue_button)
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			main.refresh()
			await tree.process_frame
			await click.call(hud.journal.button)
			check.call(hud.journal.panel.visible and outcome in hud.journal.panel.notice.text
				and "−4 HP" in outcome and str(count) in outcome,
				"Журнал зберігає фактичне очищення й ціну · %s · %d" % [locale, count])
	Localization.apply_locale("uk")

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

func face_down_rewards(panel: Control) -> bool:
	if panel.rewards.get_child_count() != 3:
		return false
	for column: VBoxContainer in panel.rewards.get_children():
		var card := column.get_child(0) as Button
		var label := Localization.text("decision.face_down_reward", {"position": column.get_index() + 1})
		if column.get_child_count() != 1 or card.icon == null \
			or not card.icon.resource_path.ends_with("/card_back_player.png") \
			or not card.text.is_empty() or not card.tooltip_text.is_empty() \
			or not card.accessibility_description.is_empty() or card.accessibility_name != label:
			return false
	return true

func reward_card_rects(popup: Control) -> Array[Rect2]:
	var bounds: Array[Rect2] = []
	for column: Control in popup.rewards.get_children():
		bounds.append(column.get_child(0).get_global_rect())
	return bounds

func reward_description_fits(popup: Control, row_top: float) -> bool:
	var title: Label = popup.reward_name
	var description: Label = popup.reward_description
	var header: Rect2 = popup.reward_header.get_global_rect()
	var title_bounds := title.get_global_rect()
	var detail_bounds := description.get_global_rect()
	return title.is_visible_in_tree() and not title.text.is_empty() and not description.text.is_empty() \
		and title.get_visible_line_count() == title.get_line_count() \
		and description.get_visible_line_count() == description.get_line_count() \
		and header.encloses(title_bounds) and header.encloses(detail_bounds) \
		and title_bounds.end.y < detail_bounds.position.y and detail_bounds.end.y < row_top

func wait_for_reward_result(popup: Control) -> bool:
	var deadline := tree.create_timer(2.0)
	while not popup.reward_result.is_visible_in_tree() and deadline.time_left > 0.0:
		await tree.process_frame
	var ready: bool = popup.reward_result.is_visible_in_tree()
	if not ready:
		check.call(false, "Після перевертання видно опис і кнопку підтвердження")
	return ready

func revealed_rewards(panel: Control, chosen: int) -> bool:
	if panel.rewards.get_child_count() != 3 or not panel.reward_result.is_visible_in_tree():
		return false
	for column: VBoxContainer in panel.rewards.get_children():
		var card := column.get_child(0) as Button
		var picture := card.get_node_or_null("Picture") as TextureRect
		var highlight: Panel = card.get_node("RewardHighlight")
		var is_chosen := column.get_index() == chosen
		if picture == null or picture.texture == null or card.button_pressed != is_chosen \
				or highlight.visible != is_chosen or card.modulate != Color.WHITE \
				or card.focus_mode != Control.FOCUS_NONE:
			return false
	return true

func verify_reward_art(main: Node, panel: Control) -> void:
	var run: DungeonRun = main.run
	var expected_marks := {
		"purified_vow": [["−3", ""], ["−1", "вибір карти"]],
		"purification_scroll": [["−1", "з колоди"]],
		"forbidden_ritual": [["−4", ""], ["−1", "з колоди"]],
		"endurance_mark": [["−2", "перший удар ворога\nу кожному бою"]],
	}
	var groups := [
		["empowered_defend", "restrained_step"],
		["step_back", "blade"],
		["oath_strike", "forbidden_technique"],
		["rest", "bitter_potion"],
		["dark_resolve", "purified_vow"],
		["purification_scroll", "forbidden_ritual"],
		["endurance_mark"],
		["hollow_gaze"],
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
			elif id in ["dark_resolve", "step_back", "restrained_step"]:
				verify_reward_draw_symbols(column.get_child(0), id)
			elif expected_marks.has(id):
				check.call(reward_marks_match(column.get_child(0), expected_marks[id]),
					"На лиці нагороди видно всі позначки · " + id)

func reward_marks_match(card: Control, expected: Array) -> bool:
	var footer: Control = card.get_node("Footer")
	var cells := footer.get_node("Effects").get_children()
	if cells.size() != expected.size():
		return false
	for index in cells.size():
		var cell: Control = cells[index]
		var icon: TextureRect = cell.get_node("Content/Metric/Icon")
		var value: Label = cell.get_node("Content/Metric/Value")
		var caption: Label = cell.get_node("Content/Caption")
		var metric_bounds := icon.get_global_rect().merge(value.get_global_rect())
		if icon.texture == null or not value.visible or value.text != expected[index][0] \
				or not footer.get_global_rect().encloses(metric_bounds):
			return false
		var expected_caption: String = expected[index][1]
		if caption.visible == expected_caption.is_empty():
			return false
		if caption.visible and (caption.text != expected_caption
				or not cell.get_global_rect().encloses(caption.get_global_rect())):
			return false
	return true

func verify_reward_draw_symbols(card: Control, id: String) -> void:
	var footer: Control = card.get_node("Footer")
	var symbols: Control = footer.get_node("IntentSymbols")
	var picture: Control = card.get_node("Picture")
	var draw_index := 1 if id == "restrained_step" else 0
	var expected_count := 1 if id == "step_back" else 2
	var expected_amount := "+1" if id == "restrained_step" else "+2"
	var expected_condition := "без атак" if id == "restrained_step" else ""
	check.call(symbols.visible and symbols.metrics.size() == expected_count
		and symbols.metrics[draw_index].icon == "draw" and symbols.metrics[draw_index].value == expected_amount
		and symbols.metrics[draw_index].tags == ["arrow"] and symbols.markers_beside_values()
		and symbols.condition_caption(symbols.metrics[draw_index]) == expected_condition
		and symbols.contents_fit() and is_equal_approx(picture.size.y, 83.0)
		and footer.get_global_rect().encloses(symbols.get_global_rect()),
		"Позначка наступного добору й повна ілюстрація на лиці нагороди · " + id)
