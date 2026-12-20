extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Scene := preload("res://game/RunScreen.tscn")
const Phase := DungeonRun.Phase
const Status := DungeonBattle.Statuses

var screen: RunScreen
var run: DungeonRun
var checks := 0
var failures := 0
var captures := ""
var hud: Control

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		captures = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(captures)
	var shell := Shell.instantiate()
	add_child(shell)
	screen = Scene.instantiate()
	shell.add_child(screen)
	hud = screen.hud
	run = screen.run
	Localization.apply_locale("uk")
	if not check(run.start(71), "Штатний реєстр запускає F"):
		await finish(shell)
		return
	shell.install_battle(screen)
	# Перший попап тримає ввід заблокованим до підтвердження.
	screen.enemy_intro.continue_button.pressed.emit()
	screen.get_node("Board").cancel_roll()
	run.encounter("enemy_rotting_guard")
	run.face = 5
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["lab_counterstrike", "step_back", "strike", "lunge"])
	run.command("keep", [], run.revision)
	run.hero.block = 3
	screen.refresh()
	await verify_counterstrike_hand()
	await verify_cards()
	await verify_effects()
	await verify_order_and_condition()
	await verify_prepared_bonuses()
	await verify_vow_display()
	await verify_bonus_cards()
	await verify_periodic_marker()
	await verify_enemy_block_card()
	await verify_defense_forecast()
	await verify_seal_forecast()
	await verify_enemy_effect_tooltip()
	await verify_attack_card_marks()
	verify_reward_cleansing_notice()
	await finish(shell)

func verify_attack_card_marks() -> void:
	var ids: Array[String] = [
		"lab_break_stance", "lab_piercing_strike", "lab_injuring_strike", "lab_deep_cut", "lab_interrupting_strike",
	]
	var amounts := ["−50%", "+25%", "−20%", "−3", "×"]
	var captions := {
		"uk": ["новий блок", "шкода далі\nпри пробитті", "Завдає\nпри пробитті", "HP ×2\nпри пробитті", "зрив підгот."],
		"en": ["new block", "later attacks\non HP loss", "Deals\non HP loss", "HP ×2\non HP loss", "cancel prep"],
	}
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_rotting_guard")
		run.face = 1
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		run.battle.deck.hand.assign(ids)
		hud.render(run)
		await frames()
		for index in ids.size():
			var hero_bonus := ids[index] == "lab_piercing_strike"
			check(attack_mark_matches(hud.hand.get_child(index), amounts[index], captions[locale][index], hero_bonus),
				"Другий ефект у руці · %s · %s" % [ids[index], locale])
		run.phase = Phase.REWARD
		run.reward_source = "battle"
		var rewards: HBoxContainer = hud.decision_popup.rewards
		for index in ids.size():
			run.reward_ids.assign([ids[index], "rest", "blade"])
			hud.render(run)
			rewards.revealed_reward = ids[index]
			hud.render(run)
			await frames()
			var card: Control = rewards.get_child(0).get_child(0)
			var hero_bonus := ids[index] == "lab_piercing_strike"
			check(attack_mark_matches(card, amounts[index], captions[locale][index], hero_bonus),
				"Другий ефект у відкритій нагороді · %s · %s" % [ids[index], locale])
	Localization.apply_locale("uk")

func attack_mark_matches(card: Control, amount: String, text: String, hero_bonus := false) -> bool:
	var effects := card.get_node_or_null("Footer/Effects")
	if effects == null or effects.get_child_count() != 2:
		return false
	var cell: Control = effects.get_child(1)
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var value: Label = cell.get_node("Content/Metric/Value")
	var caption: Label = cell.get_node("Content/Caption")
	var bounds := icon.get_global_rect().merge(value.get_global_rect()).merge(caption.get_global_rect())
	var target_matches := target_mark_matches(cell, "HeroTarget", "●", Color(0.651, 0.808, 1)) if hero_bonus \
		else target_mark_matches(cell, "EnemyTarget", "◆", Color(0.949, 0.635, 0.545))
	var compact_value := not amount.ends_with("%") or value.get_theme_font_size("font_size") == 14
	var divider: VSeparator = cell.get_node("Divider")
	var divider_bounds := divider.get_global_rect()
	var first: Control = effects.get_child(0)
	return icon.texture != null and value.text == amount and caption.text == text and target_matches \
		and compact_value and caption.get_theme_constant("line_spacing") == -1 \
		and caption.get_visible_line_count() == caption.get_line_count() \
		and not icon.get_global_rect().intersects(value.get_global_rect()) \
		and cell.get_global_rect().encloses(bounds) and (effects as Control).get_global_rect().encloses(bounds) \
		and divider.visible and first.get_global_rect().end.x <= divider_bounds.position.x \
		and divider_bounds.end.x <= cell.get_global_rect().position.x

func target_mark_matches(cell: Control, target: String, glyph: String, expected_color: Color) -> bool:
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var badge := icon.get_node_or_null(target) as Label
	var other_badge := icon.get_node_or_null("HeroTarget" if target == "EnemyTarget" else "EnemyTarget") as Label
	var caption: Label = cell.get_node("Content/Caption")
	return badge != null and badge.visible and badge.text == glyph \
		and other_badge != null and not other_badge.visible \
		and badge.get_theme_color("font_color").is_equal_approx(expected_color) \
		and icon.self_modulate.is_equal_approx(expected_color) \
		and caption.get_theme_color("font_color").is_equal_approx(expected_color)

func verify_reward_cleansing_notice() -> void:
	run.start(19, "hardcore")
	run.route[1] = {"kind": "battle", "id": "enemy_bone_priest"}
	run.open_rewards("battle")
	run.add_corruption(1)
	run.reward_ids.assign(["purification_scroll"])
	if not check(run.command("reward", "purification_scroll", run.revision)
			and run.phase == Phase.ROLL_INTENT and run.battle.enemy.id == "enemy_bone_priest",
			"Сувій Очищення відкриває наступний бій"):
		return
	hud.render(run)
	check(not hud.notice_stone.visible and run.notices.size() == 1
		and hud.journal.entry_cleansing == run.notices,
		"Під час кидка очищення від нагороди є в журналі без банера")
	run.face = 1
	run.finish_roll(run.roll_id)
	hud.render(run)
	check(run.phase == Phase.MULLIGAN and not hud.notice_stone.visible
		and hud.journal.entry_cleansing.size() == 1 and hud.journal.entry_cleansing[0].id == "purification_scroll",
		"На стартовій руці банер нагороди схований, а Сувій Очищення є в журналі")

func verify_defense_forecast() -> void:
	Localization.apply_locale("uk")
	run.hero.hp = run.hero.hp_max
	run.encounter("enemy_rotting_guard")
	run.face = 5
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	var fight := run.battle
	fight.block = 4
	fight.create_statuses()
	fight.statuses.apply(Status.BONE_WEAKNESS, "intent_4")
	fight.statuses.begin_exchange()
	fight.deck.hand.assign(["defend", "lab_counterstrike", "strike"])
	for index in range(3):
		run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	var row: Array[Button] = hud.arena.staged
	if not check(row.size() == 3, "Ряд містить захист, комбіновану карту й атаку"):
		return
	check(row[0].get_node("PreparedOrder/Value").text == "1" and row[1].get_node("PreparedOrder/Value").text == "2"
		and row[2].get_node("PreparedOrder/Value").text == "3" and "Порядок розіграшу: 2." in row[1].tooltip_text
		and not row[1].get_node("PreparedOrder").get_global_rect().intersects(row[1].get_node("Name").get_global_rect()),
		"Карти на арені показують порядок розіграшу")
	var defense: Control = row[0].get_node("Forecast/Metrics")
	check(not defense.get_node("Damage").is_visible_in_tree()
		and defense.get_node("Block/Value").text == "+4" and "4 нового блоку" in row[0].tooltip_text,
		"Кісткова неміч знижує прогноз захисту з 5 до 4 нового блоку")
	var combined: Control = row[1].get_node("Forecast/Metrics")
	var hit: Label = combined.get_node("Damage")
	var block: Control = combined.get_node("Block")
	check(hit.is_visible_in_tree() and hit.text == "→ 2 HP" and block.is_visible_in_tree()
		and block.get_node("Value").text == "+2" and hit.get_global_rect().end.x < block.get_global_rect().position.x,
		"Контрудар показує втрату 2 HP ворога і 2 нового блоку героя окремо")
	var attack: Control = row[2].get_node("Forecast/Metrics")
	check(attack.get_node("Damage").text == "→ 6 HP" and not attack.get_node("Block").is_visible_in_tree()
		and values()[1] == "6", "Чиста атака показує лише втрату HP, підсумок блоку збігається з картами")
	var current: Label = hud.card_summary.get_node("Content/Row/Heading")
	var next_preview: Control = hud.next_turn_preview
	var next_values: Label = next_preview.get_node("Content/Values")
	var next: Dictionary = BattlePreview.calculate(fight, [], true).next_turn
	check("Ворог −8 HP" in current.text and current.text.begins_with("Цей хід")
		and current.get_visible_line_count() == current.get_line_count(),
		"Поточний хід показує фактичну втрату HP після блоку")
	check(next_preview.visible and next_values.text == "Енергія %d · Добір %d · Перенесений блок %d" % [next.energy, next.draw, next.hero_block]
		and hud.turn_forecast.get_global_rect().end.y < hud.hand.get_global_rect().position.y
		and is_equal_approx(hud.card_summary.get_global_rect().end.y, next_preview.global_position.y)
		and next_values.text in hud.card_summary.tooltip_text,
		"Наступний хід показує прогноз ресурсів без перекриття руки")
	verify_forecast_insets()
	verify_hero_portrait("Вартовий")
	verify_deck_tooltip("Колода", "Карт для добору · %d")
	await capture("defense-forecast-uk")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check(current.text.begins_with("This Turn") and "Enemy −8 HP" in current.text
		and next_values.text.begins_with("Energy ") and "Play order: 2." in row[1].tooltip_text,
		"Порядок і обидва прогнози оновлюються після зміни мови")
	await frames()
	verify_forecast_insets()
	verify_hero_portrait("The Guardian")
	verify_deck_tooltip("Deck", "Cards to draw · %d")
	await capture("defense-forecast-en")
	check("2 new block" in row[1].tooltip_text and "2 HP lost" in row[1].tooltip_text,
		"Переклад комбінованої підказки зберігає прогноз атаки й блоку")
	run.command("undo", 0, run.revision)
	screen.refresh()
	await frames()
	check(hud.arena.staged[0].get_node("Forecast/Metrics/Block/Value").text == "+2" and values()[1] == "2",
		"Повернення карти захисту знімає її блок і зберігає прогноз комбінованої карти")
	check(hud.arena.staged[0].get_node("PreparedOrder/Value").text == "1"
		and hud.arena.staged[1].get_node("PreparedOrder/Value").text == "2",
		"Повернення карти перераховує порядок тих, що лишилися")

func verify_forecast_insets() -> void:
	var current: Control = hud.card_summary
	var next: Control = hud.next_turn_preview
	var current_label: Label = current.get_node("Content/Row/Heading")
	var next_heading: Label = next.get_node("Content/Heading")
	var next_values: Label = next.get_node("Content/Values")
	var divider: Control = next.get_node("Divider")
	var frame: Rect2 = hud.turn_forecast.get_global_rect()
	var line := divider.get_global_rect()
	check(frame.grow(-8).encloses(current_label.get_global_rect())
		and frame.grow(-8).encloses(next_heading.get_global_rect())
		and frame.grow(-8).encloses(next_values.get_global_rect())
		and frame.encloses(line) and line.size.x >= frame.size.x - 28
		and is_equal_approx(line.position.y, current.get_global_rect().end.y)
		and next_heading.global_position.y > line.end.y,
		"Обидва рядки в одній рамці з довгою рискою й відступами (%s)" % TranslationServer.get_locale())

func verify_hero_portrait(expected_name: String) -> void:
	var hero: Label = hud.get_node("Hero")
	var portrait: TextureRect = hud.get_node("HeroArt")
	var niche: Panel = hud.get_node("HeroNiche")
	var border := niche.get_theme_stylebox("panel") as StyleBoxTexture
	var name_bounds := hero.get_global_rect()
	var portrait_bounds := portrait.get_global_rect()
	var niche_bounds := niche.get_global_rect()
	var name_area_center := Vector2(niche_bounds.get_center().x,
		lerpf(portrait_bounds.end.y, niche_bounds.end.y - border.get_texture_margin(SIDE_BOTTOM), 0.5))
	check(hero.text == expected_name and hero.get_visible_line_count() == 1
		and name_bounds.get_center().is_equal_approx(name_area_center),
		"Ім’я по центру між портретом і нижньою рамкою (%s)" % expected_name)
	var arch: Control = hud.get_node("HeroArchivolt")
	check(is_equal_approx(portrait_bounds.get_center().x, niche_bounds.get_center().x)
		and is_equal_approx(name_bounds.size.y, 28.0)
		and is_equal_approx(portrait_bounds.end.y, name_bounds.position.y)
		and portrait.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED
		and arch.get_global_rect().is_equal_approx(portrait_bounds),
		"Портрет і маска заповнюють місце над полем імені (%s)" % expected_name)

func verify_deck_tooltip(caption: String, hint_format: String) -> void:
	var stone: Control = hud.get_node("DrawStone")
	var label: Label = hud.get_node("Draw")
	var count := run.battle.deck.draw_pile.size()
	var back: Control = hud.get_node("DrawIcon")
	move_pointer(back.get_global_rect().get_center())
	check(label.text == caption and label.tooltip_text.is_empty()
		and stone.tooltip_text == hint_format % count and get_viewport().gui_get_hovered_control() == stone,
		"Кількість карт видно при наведенні на сорочку колоди (%s)" % TranslationServer.get_locale())
	move_pointer(Vector2.ZERO)

func verify_seal_forecast() -> void:
	Localization.apply_locale("uk")
	run.hero.hp = run.hero.hp_max
	run.encounter("enemy_bone_priest")
	run.face = 5
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	var fight := run.battle
	fight.hp = 1
	fight.deck.hand.assign(["strike"])
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	var current: Label = hud.card_summary.get_node("Content/Row/Heading")
	check("Ворог 1 → 11 HP" in current.text and hud.next_turn_preview.visible
		and fight.seal and fight.hp == 1,
		"Прогноз печаті показує 11 HP фази II без зміни стану бою")
	await capture("seal-forecast-uk")

func verify_counterstrike_hand() -> void:
	var hand_cards := run.battle.deck.hand
	var original := hand_cards.duplicate()
	var sample: Array[String] = ["defend", "strike", "lab_counterstrike", "vow", "lunge", "step_back", "defend"]
	for count in [5, 7]:
		hand_cards.assign(sample.slice(0, count))
		screen.refresh()
		await frames()
		var counter: Button = hud.hand.get_child(2)
		var footer: Control = counter.get_node("Footer")
		var effects: Control = footer.get_node("Effects")
		var attack_total: Control = footer.get_node("AttackTotal")
		var condition: Label = attack_total.get_node("Condition")
		var damage: Label = attack_total.get_node("Damage/Value")
		var strike: Button = hud.hand.get_child(1)
		check(hud.hand.get_child_count() == count
			and (is_equal_approx(counter.scale.x, 1.0) if count == 5 else counter.scale.x < 1.0)
			and not strike.get_node("Footer/AttackTotal").visible,
			"Контрудар у штатній розкладці руки на %d карт" % count)
		check(effects.get_child_count() == 2
			and effects.get_child(0).get_node("Content/Metric/Value").text == "3"
			and effects.get_child(1).get_node("Content/Metric/Value").text == "3"
			and attack_total.visible and damage.text == "6"
			and damage.get_theme_color("font_color").is_equal_approx(Color("#e9cb7e")),
			"Контрудар у руці на %d карт показує 3 шкоди, 3 блоку й золоту 6" % count)
		for locale in ["uk", "en"]:
			Localization.apply_locale(locale)
			hud.relocalize_battle()
			await frames()
			var lower := condition.get_global_rect().merge(damage.get_global_rect())
			check(condition.text == ("Проти атаки" if locale == "uk" else "Vs. attack")
				and footer.get_global_rect().encloses(lower)
				and effects.get_global_rect().end.y < lower.position.y
				and condition.get_global_rect().end.x < damage.get_global_rect().position.x,
				"Контрудар у руці на %d карт · обидва рядки в рамці · %s" % [count, locale])
			await capture("counterstrike-hand-%d-%s" % [count, locale])
		Localization.apply_locale("uk")
	hand_cards.assign(original)
	screen.refresh()

func verify_cards() -> void:
	var fight := run.battle
	var initial_rng := run.rng.state
	var initial_enemy_hp := fight.hp
	await frames()
	check(values().slice(0, 3) == ["0", "0", "0"] and hud.get_node_or_null("NextTurn") == null, "Порожній підсумок і відсутня стара панель")
	var counter: Button = hud.hand.get_child(0)
	check("оголошений намір ворога містить атаку" in counter.tooltip_text
		and "6 шкоди" in counter.tooltip_text,
		"Контрудар показує умову бонусної шкоди українською")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check("announced enemy intent includes an attack" in counter.tooltip_text and "6 damage" in counter.tooltip_text,
		"Контрудар показує умову бонусної шкоди англійською")
	Localization.apply_locale("uk")
	hud.relocalize_battle()
	screen._on_action("card", 0, run.revision)
	await frames()
	check(values().slice(0, 3) == ["6", "3", "1"], "Контрудар проти оголошеної атаки · шкода, блок, резерв")
	check("+3 шкоди проти оголошеної атаки ворога" in hud.arena.staged[0].tooltip_text,
		"Прогноз Контрудару пояснює джерело додаткової шкоди")
	await capture("counterstrike-uk")
	screen._on_action("card", 0, run.revision)
	await frames()
	check(values() == ["6", "6", "2", "+2"], "Крок Назад додає блок і добір")
	check("Крок Назад — +2" in hud.card_summary.tooltip_text and "Крок Назад" not in hud.hero_effects.tooltip_text,
		"Відкладений добір має єдине джерело на HUD")
	check(fight.hp == initial_enemy_hp and run.hero.block == 3 and run.rng.state == initial_rng,
		"Прогноз зберігає HP, блок і RNG живого бою")
	screen._on_action("undo", 1, run.revision)
	await frames()
	check(values().slice(0, 3) == ["6", "3", "1"] and values().size() == 3, "Повернення карти знімає всі її ефекти")
	await wait_returns()

func verify_effects() -> void:
	var fight := run.battle
	screen._on_action("card", fight.deck.hand.find("step_back"), run.revision)
	fight.player.block = 6
	fight.first_hit_reduction = 2
	var first: BoxContainer = hud.hero_effects.get_node("Content/First")
	var second: BoxContainer = hud.hero_effects.get_node("Content/Second")
	var ids := [Status.FLESH_ROT, Status.EXHAUSTION, Status.MUSCLE_DECAY, Status.BONE_WEAKNESS]
	for count in range(1, 6):
		if count > 1:
			fight.create_statuses()
			fight.statuses.apply(ids[count - 2], "intent_4")
			fight.statuses.begin_exchange()
		if count == 1:
			fight.player.block = 0
		screen.refresh()
		await frames()
		check(first.get_child_count() == mini(count, 3) and second.get_child_count() == maxi(count - 3, 0),
			"Комірка вміщує %d ефектів у погодженій кількості рядків" % count)
		check("Знак Витримки" in hud.hero_effects.tooltip_text and "Крок Назад" not in hud.hero_effects.tooltip_text,
			"Пасив і картковий добір рознесено")
		await capture("effects-%d" % count)
	check("Кісткова неміч" in hud.hero_effects.tooltip_text and "Гниття плоті" in hud.hero_effects.tooltip_text,
		"Повний опис усіх ефектів")
	hud.hero_effects.grab_focus()
	var inspect := InputEventJoypadButton.new()
	inspect.button_index = JOY_BUTTON_X
	inspect.pressed = true
	get_viewport().push_input(inspect)
	check(hud.navigation.details.visible and "Кісткова неміч" in hud.navigation.description.text,
		"X відкриває повний опис ефектів героя")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	await frames()
	check("Bone Weakness" in hud.navigation.description.text and "Step Back" in hud.card_summary.tooltip_text,
		"Перемикання на англійську оновлює відкриті деталі")
	await capture("effects-5-en")
	var portrait: Control = hud.get_node("HeroNiche")
	var deck: Control = hud.get_node("DrawStone")
	var oath: Control = hud.get_node("Oath")
	check(is_equal_approx(portrait.get_global_rect().get_center().x, deck.get_global_rect().get_center().x)
		and portrait.get_global_rect().end.x < oath.get_global_rect().position.x
		and hud.get_node("HeroArt").get_global_rect().is_equal_approx(hud.get_node("HeroArchivolt").get_global_rect()),
		"Портрет і маска під колодою, Клятва праворуч")
	var header: Control = hud.get_node("TopStrip")
	check(header.get_global_rect().encloses(first.get_global_rect()) and header.get_global_rect().encloses(second.get_global_rect())
		and first.get_global_rect().end.y <= second.get_global_rect().position.y, "Обидва рядки в межах рамки")

func verify_order_and_condition() -> void:
	var fight := run.battle
	fight.statuses.clear("battle_end")
	fight.prepared.clear()
	fight.deck.hand.assign(["strike", "lunge", "guarded_step"])
	fight.player.energy = 3
	fight.block = 6
	screen.refresh()
	screen._on_action("card", 0, run.revision)
	screen._on_action("card", 0, run.revision)
	await frames()
	check(values()[0] == "11", "Удар знімає блок, наступний Випад дає 5")
	screen._on_action("undo", 0, run.revision)
	await frames()
	check(values()[0] == "8", "Після повернення Удару Випад бачить блок")
	screen._on_action("undo", 0, run.revision)
	await wait_returns()
	screen._on_action("card", 0, run.revision)
	await frames()
	check(values().has("+1") and "Guarded Step" in hud.card_summary.tooltip_text and "Guarded Step" not in hud.hero_effects.tooltip_text,
		"ЕН Вартового Кроку видно лише в підсумку ряду")
	screen._on_action("card", 0, run.revision)
	await frames()
	check(not values().has("+1"), "Додавання атаки скасовує умовну ЕН Вартового Кроку")

func verify_prepared_bonuses() -> void:
	Localization.apply_locale("uk")
	hud.relocalize_battle()
	run.encounter("enemy_rotting_guard")
	run.face = 4
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["guarded_step", "step_back"])
	run.command("keep", [], run.revision)
	run.command("card", 0, run.revision)
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	check(values() == ["0", "9", "2", "+4", "+2", "+1"]
		and "буде підготовлено" in hud.card_summary.tooltip_text, "Поточний ряд і прогноз нового +4 розділені")
	check(run.battle.prepared_bonus().is_empty(), "Прогноз не створює підготовку в живому бою")
	check(marker(hud.card_summary.get_node("Content/Row/Metrics").get_child(3)) == "◷",
		"Майбутній бонус ворога має годинник")
	run.command("end", null, run.revision)
	run.face = 5
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["lab_interrupting_strike"])
	screen.refresh()
	await frames()
	check(values() == ["0", "0", "0", "+4", "+2", "+1"]
		and "витратить підготовку" in hud.card_summary.tooltip_text
		and "Добрано +2" in hud.card_summary.tooltip_text and "дав +1 ЕН" in hud.card_summary.tooltip_text,
		"Наступний хід зберігає підготовку і показує зараховані бонуси карт навіть за порожнього ряду")
	check("+4" not in hud.hero_effects.tooltip_text and "Добрано +2" not in hud.hero_effects.tooltip_text,
		"Підготовка й зараховані бонуси не дублюються в ефектах героя")
	check(marker(hud.card_summary.get_node("Content/Row/Metrics").get_child(3)).is_empty(),
		"Бонус ворога в поточній відповіді показується без годинника")
	var interruption: Button = hud.hand.get_child(0)
	check("5 шкоди" in interruption.tooltip_text and "підготовку ворога навіть крізь блок" in interruption.tooltip_text
		and attack_mark_matches(interruption, "×", "зрив підгот."), "Зрив замаху показує шкоду й зрив українською")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check("5 damage" in interruption.tooltip_text and "existing enemy preparation even through block" in interruption.tooltip_text
		and attack_mark_matches(interruption, "×", "cancel prep"), "Зрив замаху показує шкоду й зрив англійською")
	Localization.apply_locale("uk")
	hud.relocalize_battle()
	await capture("bonus-next-turn")
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	check(values().slice(0, 3) == ["5", "0", "1"] and "+4" not in values() and "Підготовку зірвано" in hud.card_summary.tooltip_text
		and run.battle.prepared_bonus().damage == 4, "Запланований зрив прибирає +4 лише з прогнозу")
	await capture("bonus-disrupted")
	run.command("undo", 0, run.revision)
	screen.refresh()
	await frames()
	check("+4" in values(), "Повернення Переривального Удару відновлює +4 в підсумку")
	run.command("end", null, run.revision)
	run.face = 1
	run.finish_roll(run.roll_id)
	screen.refresh()
	await frames()
	check(values().size() == 3 and run.battle.prepared_bonus().is_empty(), "Витрачений бонус і бонуси минулого старту зникають")
	await verify_ritual_warning()

func verify_ritual_warning() -> void:
	run.hero.hp = run.hero.hp_max
	run.encounter("enemy_bone_priest")
	run.face = 4
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	screen.refresh()
	await frames()
	var first: Control = hud.hero_effects.get_node("Content/First")
	check(values() == ["0", "0", "0"] and run.battle.status_state().pending.is_empty()
		and "Ритуал ворога" in first.get_child(0).get_node("Content/Metric/Value").text
		and "буде підготовлено" in hud.hero_effects.tooltip_text,
		"Порожній ряд і каст підготовки показують попередження в ефектах героя")
	await capture("ritual-warning")
	run.command("end", null, run.revision)
	run.face = 2
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["lab_interrupting_strike"])
	screen.refresh()
	await frames()
	check(values() == ["0", "0", "0"] and "витратить підготовку" in hud.hero_effects.tooltip_text
		and "Гниття плоті" in hud.hero_effects.tooltip_text, "Оголошена атака попереджає про реалізацію Ритуалу")
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	check("Гниття плоті" not in hud.hero_effects.tooltip_text and "Підготовку зірвано" in hud.card_summary.tooltip_text,
		"Переривальний Удар прибирає попередження з прогнозу")
	run.command("undo", 0, run.revision)
	run.command("end", null, run.revision)
	run.face = 1
	run.finish_roll(run.roll_id)
	screen.refresh()
	await frames()
	check("Гниття плоті" in hud.hero_effects.tooltip_text and "активно" in hud.hero_effects.tooltip_text
		and first.get_children().all(func(cell: Control): return "Ритуал ворога" not in cell.get_node("Content/Metric/Value").text),
		"Після реалізації ритуалу комірка показує накладене Гниття")

func verify_vow_display() -> void:
	run.hero.hp = run.hero.hp_max
	run.encounter("enemy_rotting_guard")
	run.face = 4
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["vow", "guarded_step", "strike"])
	run.command("keep", [], run.revision)
	screen.refresh()
	await frames()
	var vow: Button = hud.hand.get_child(0)
	var vow_effect: Control = vow.get_node("Footer/Effects").get_child(1)
	var step_effect: Control = hud.hand.get_child(1).get_node("Footer/Effects").get_child(1)
	check(not vow_effect.get_node("Content/Metric/Icon/Marker").visible
		and vow_effect.get_node("Content/Caption").text == "цього ходу"
		and "після Обітниці в цьому ж ході" in vow.tooltip_text, "Обітниця пояснює бонус цього ходу без годинника")
	check(target_mark_matches(vow_effect, "HeroTarget", "●", Color(0.651, 0.808, 1)),
		"Обітниця показує блакитну позначку ефекту на героя")
	check(step_effect.get_node("Content/Metric/Icon/Marker").visible, "Відкладена енергія лишає позначку часу")
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	var summary_bonus: Control = hud.card_summary.get_node("Content/Row/Metrics").get_child(4)
	check(not summary_bonus.get_node("Content/Metric/Icon/Marker").visible
		and "в цьому ж ході" in summary_bonus.tooltip_text, "Бонус Обітниці у підсумку без годинника")
	await capture("vow-this-turn")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check("after Vow deals 3 extra damage this turn" in hud.arena.staged[0].tooltip_text
		and hud.arena.staged[0].get_node("Footer/Effects").get_child(1).get_node("Content/Caption").text == "this turn",
		"Англійський опис вказує поточний хід")

func verify_bonus_cards() -> void:
	Localization.apply_locale("uk")
	run.encounter("enemy_rotting_guard")
	run.face = 1
	run.finish_roll(run.roll_id)
	var fight := run.battle
	fight.deck.hand.assign(["oath_strike", "defend", "restrained_step", "step_back", "dark_resolve"])
	run.command("keep", [], run.revision)
	fight.player.block = 0
	fight.block = 2
	screen.refresh()
	await frames()
	var oath_hit: Button = hud.hand.get_child(0)
	var restrained: Button = hud.hand.get_child(2)
	var retreat: Button = hud.hand.get_child(3)
	var dark: Button = hud.hand.get_child(4)
	check("у героя є хоча б 1 блок" in oath_hit.tooltip_text and marker(oath_hit.get_node("Footer/Effects").get_child(1)) == "?",
		"Клятвений Удар має умовний бонус без відкладення й пояснює чий блок")
	check("5 блоку" in restrained.tooltip_text and "рівно одну карту атаки" in restrained.tooltip_text
		and marker(restrained.get_node("Footer/Effects").get_child(1)) == "◷?"
		and marker(retreat.get_node("Footer/Effects").get_child(1)) == "◷"
		and marker(dark.get_node("Footer/Effects").get_child(0)) == "◷"
		and marker(dark.get_node("Footer/Effects").get_child(1)).is_empty(),
		"Годинник позначає добір, Скверна застосовується зараз")
	await capture("card-bonuses-uk")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check("hero has at least 1 block just before this attack" in oath_hit.tooltip_text, "Умова Клятвеного Удару англійською")
	check("5 block" in restrained.tooltip_text and "exactly one attack card" in restrained.tooltip_text,
		"Стриманий Крок показує нову умову англійською")
	for card in [restrained, retreat, dark]:
		check("share a limit of 2 extra cards per turn" in card.tooltip_text, "Спільний ліміт добору в підказці")
	await capture("card-bonuses-en")
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	check(values()[0] == "6", "Сам блок ворога не посилює Клятвений Удар")
	run.command("undo", 0, run.revision)
	run.command("card", fight.deck.hand.find("defend"), run.revision)
	run.command("card", fight.deck.hand.find("oath_strike"), run.revision)
	screen.refresh()
	await frames()
	check(values()[0] == "11", "Блок героя перед Клятвеним Ударом додає +5")
	run.command("card", fight.deck.hand.find("dark_resolve"), run.revision)
	run.command("undo", 1, run.revision)
	run.command("card", fight.deck.hand.find("step_back"), run.revision)
	screen.refresh()
	await frames()
	check(values().count("+2") == 1 and values().count("+1") == 1 and not values().has("+4"),
		"Два джерела добору дають разом +2, а Скверна додається окремо")

func verify_periodic_marker() -> void:
	Localization.apply_locale("uk")
	run.encounter("enemy_rotting_guard")
	run.face = 1
	run.finish_roll(run.roll_id)
	run.battle.deck.hand.assign(["lab_deep_cut", "lab_injuring_strike"])
	run.command("keep", [], run.revision)
	run.command("card", 0, run.revision)
	run.command("card", 0, run.revision)
	screen.refresh()
	await frames()
	var summary: Control = hud.card_summary.get_node("Content/Row/Metrics")
	check("Розсічення" in summary.get_child(3).tooltip_text and marker(summary.get_child(3)) == "◷"
		and "Травмування" in summary.get_child(4).tooltip_text and marker(summary.get_child(4)).is_empty(),
		"У підсумку майбутні тики Розсічення відрізняються від негайного Травмування")
	await capture("status-bonuses")

func verify_enemy_block_card() -> void:
	run.encounter("enemy_rotting_guard")
	run.face = 4
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	var fight := run.battle
	fight.create_statuses()
	fight.statuses.apply(Status.BROKEN_STANCE, "lab_break_stance")
	fight.statuses.begin_exchange()
	screen.refresh()
	await frames()
	var cell: Control = hud.get_node("Intent/Footer/Effects").get_child(1)
	check(int(fight.intent.block) == 6 and cell.get_node("Content/Metric/Value").text == "3" and marker(cell) == "◷",
		"Карта наміру показує 3 майбутнього блоку зі Зривом Стійки")
	var planned: Control = hud.enemy_statuses.get_node("Content/Row/Metrics").get_child(0)
	check(planned.get_node("Content/Metric/Value").text == "3" and marker(planned) == "◷",
		"Індикатор біля портрета ворога теж показує 3 майбутнього блоку")
	await capture("broken-stance-intent")

func verify_enemy_effect_tooltip() -> void:
	run.encounter("enemy_catacomb_whisper")
	run.face = 1
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	run.battle.block = 3
	screen.refresh()
	await frames()
	var statuses: Control = hud.enemy_statuses
	var metrics: Control = statuses.get_node("Content/Row/Metrics")
	var tooltip: PanelContainer = statuses.get_node("EffectTooltip")
	var label: Label = tooltip.get_node("Description")
	var action_hint: Control = hud.turn_hint_stone
	if not check(metrics.get_child_count() >= 2 and action_hint.is_visible_in_tree(),
		"У бою з Шепотом одночасно видно індикатори ворога й підказку ходу"):
		return
	for locale in ["uk", "en"]:
		Localization.apply_locale(locale)
		hud.relocalize_battle()
		move_pointer(metrics.get_child(-1).get_global_rect().get_center())
		await frames()
		var bounds := tooltip.get_global_rect()
		check(tooltip.is_visible_in_tree() and label.text == Localization.text("status.whisper")
			and statuses.get_tooltip(Vector2.ZERO).is_empty()
			and label.get_line_count() > 1 and label.get_visible_line_count() == label.get_line_count(),
			"Довгий опис Шепоту переноситься без обрізання і дублювання (%s)" % locale)
		check(is_equal_approx(bounds.size.x, 213.0) and hud.get_rect().encloses(bounds)
			and bounds.position.y > statuses.get_global_rect().end.y and not bounds.intersects(action_hint.get_global_rect()),
			"Компактна панель під ефектами вміщується поруч із підказкою ходу (%s)" % locale)
		await capture("enemy-effect-tooltip-" + locale)
		var long_height := tooltip.size.y
		move_pointer(metrics.get_child(0).get_global_rect().get_center())
		await frames()
		check(tooltip.visible and tooltip.size.y < long_height and label.text == Localization.text("status.enemy_block", {"value": "3"}),
			"Після наведення на блок панель підлаштовує висоту під коротший опис (%s)" % locale)
		move_pointer(action_hint.get_global_rect().get_center())
		await frames()
		check(not tooltip.visible, "Панель зникає після виходу курсора з ефектів (%s)" % locale)

func move_pointer(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	get_viewport().push_input(motion, true)

func marker(cell: Control) -> String:
	return cell.get_node("Content/Metric/Icon/Marker").text

func values() -> Array[String]:
	var out: Array[String] = []
	for cell in hud.card_summary.get_node("Content/Row/Metrics").get_children():
		out.append(cell.get_node("Content/Metric/Value").text)
	return out

func wait_returns() -> void:
	var deadline := Time.get_ticks_msec() + 4000
	while not hud.deck_motion.active_returns.is_empty() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame

func frames() -> void:
	for unused in 3:
		await get_tree().process_frame

func capture(label: String) -> void:
	if captures.is_empty():
		return
	RenderingServer.force_draw(true)
	var image := get_viewport().get_texture().get_image()
	check(image.save_png(captures.path_join(label + ".png")) == OK, "Кадр " + label)

func check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition

func finish(shell: Node) -> void:
	shell.queue_free()
	# Зупинені потоки звільняються після обробки аудіомікшером.
	await get_tree().create_timer(0.10).timeout
	print("Новий HUD · %d перевірок · %d помилок" % [checks, failures])
	get_tree().quit(int(failures > 0))
