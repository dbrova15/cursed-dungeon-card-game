extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Scene := preload("res://game/RunScreen.tscn")
const Phase := DungeonRun.Phase
const Status := DungeonBattle.Statuses
const HP_LOSS_ATTACK_IDS := ["lab_deep_cut", "lab_piercing_strike", "lab_injuring_strike"]

class GuardEffectRun extends TutorialRun:
	func is_guard_lesson() -> bool:
		return true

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
	await verify_vow_attack_bonus()
	await verify_conditional_attack_forecasts()
	await verify_prepared_bonuses()
	verify_guard_effect_links()
	await verify_vow_display()
	await verify_bonus_cards()
	await verify_periodic_marker()
	await verify_enemy_block_card()
	await verify_enemy_intent_cards()
	await verify_acolyte_damage_marks()
	await verify_priest_damage_marks()
	await verify_infected_whisper_states()
	await verify_rot_wave_states()
	await verify_frenzied_assault_hits()
	await verify_uneven_double_hits()
	await verify_defense_forecast()
	await verify_endurance_and_blight_labels()
	await verify_potion_labels()
	await verify_card_art_and_mulligan_banner()
	await verify_seal_forecast()
	await verify_status_detail_fields()
	await verify_stacked_status_details()
	await verify_enemy_effect_tooltip()
	await verify_attack_card_marks()
	await verify_card_price_layout()
	await verify_corner_conditions()
	verify_reward_cleansing_notice()
	await finish(shell)

func verify_guard_effect_links() -> void:
	var fixture := GuardEffectRun.new()
	if not check(fixture.start(71) and fixture.command("move", "r_1_0", fixture.revision)
		and fixture.finish_room_roll(fixture.roll_id), "Окремий сценарій ефектів Сторожа завантажено"):
		return
	var battle := fixture.battle
	battle.begin_turn(3)
	battle.end_turn()
	battle.begin_turn(0)
	battle.deck.hand.assign(["lunge", "lab_interrupting_strike", "defend"])
	for card in 3:
		battle.prepare(0)
	var forecast := BattlePreview.calculate(battle, [], true)
	var effects = hud.tutorial_effects
	effects.clear()
	effects.preview(fixture, forecast.result)
	check(effects.lunge_bonus == 0 and effects.disruption == 1
		and forecast.result.card_effects[0].attack.vs_block == 3
		and forecast.result.card_effects[1].disrupted
		and EnemyIntent.total_damage(forecast.result.response) == 7,
		"Ефекти розрізняють Випад і Зрив за фактичним прогнозом без залежності від навчальної руки")
	effects.clear()
	verify_vow_effect_rebinding(fixture)

func verify_vow_effect_rebinding(fixture: TutorialRun) -> void:
	var battle := fixture.battle
	for index in range(battle.prepared.size() - 1, -1, -1):
		battle.undo(index)
	battle.deck.hand.assign(["vow", "strike", "defend"])
	if not check(battle.prepare(0) and battle.prepare(0), "Підготовлено Обітницю й Удар"):
		return
	var effects = hud.tutorial_effects
	effects.preview(fixture, BattlePreview.calculate(battle, [], true).result)
	check(effects.visible and effects.vow_source == 0 and effects.empowered_card == 1,
		"Відблиск пов’язує Обітницю з Ударом")
	battle.undo(1)
	effects.preview(fixture, BattlePreview.calculate(battle, [], true).result)
	check(not effects.visible and effects.empowered_card == -1, "Повернення Удару прибирає відблиск Обітниці")
	if check(battle.prepare(0) and battle.prepare(0), "Між Обітницею й Ударом підготовлено Захист"):
		var result: DungeonBattle.TurnResult = BattlePreview.calculate(battle, [], true).result
		effects.preview(fixture, result)
		check(effects.vow_source == 0 and effects.empowered_card == 2 and not result.attacks.is_empty()
			and result.attacks[0].empower == 3, "Проміжний Захист не перехоплює бонус Обітниці")
		battle.undo(1)
		effects.preview(fixture, BattlePreview.calculate(battle, [], true).result)
		check(effects.vow_source == 0 and effects.empowered_card == 1,
			"Після повернення Захисту відблиск рухається разом з Ударом")
	effects.clear()

func verify_attack_card_marks() -> void:
	var ids: Array[String] = [
		"lab_break_stance", "lab_piercing_strike", "lab_injuring_strike", "lab_deep_cut", "lab_interrupting_strike",
	]
	var amounts := ["−50%", "+25%", "−20%", "−3", "×"]
	var captions := {
		"uk": ["новий блок", "", "", "", "Підготовка"],
		"en": ["new block", "", "", "", "Preparation"],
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
		verify_fortitude_oath_mark(locale)
		for index in ids.size():
			var card: Control = hud.hand.get_child(index)
			var id := ids[index]
			check(attack_mark_matches(card, id, amounts[index], captions[locale][index]),
				"Другий ефект у руці · %s · %s" % [id, locale])
			if id in HP_LOSS_ATTACK_IDS or id == "lab_interrupting_strike":
				check(ContentText.field("card", id, "tooltip") in card.tooltip_text,
					"Повна умова атаки є в підказці · %s · %s" % [id, locale])
		await capture("compact-card-in-hand-" + locale)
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
			check(attack_mark_matches(card, ids[index], amounts[index], captions[locale][index]),
				"Другий ефект у відкритій нагороді · %s · %s" % [ids[index], locale])
			if ids[index] in HP_LOSS_ATTACK_IDS or ids[index] == "lab_interrupting_strike":
				var description: Label = hud.decision_popup.reward_description
				check(description.is_visible_in_tree()
					and description.text == ContentText.field("card", ids[index], "description"),
					"Повна умова атаки є в описі нагороди · %s · %s" % [ids[index], locale])
				await capture("%s-in-reward-%s" % [ids[index], locale])
	Localization.apply_locale("uk")

func verify_card_price_layout() -> void:
	const LOWERED_COST_IDS := ["forbidden_technique", "lab_injuring_strike", "lab_counterstrike"]
	var hand_ids: Array[String] = ["forbidden_technique", "lab_injuring_strike", "lab_counterstrike", "dark_resolve", "strike"]
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_rotting_guard")
		run.face = 1
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		run.battle.deck.hand.assign(hand_ids)
		hud.render(run)
		await frames()
		for index in hand_ids.size():
			var id := hand_ids[index]
			check(card_price_fits(hud.hand.get_child(index), int(Registry.get_card(id).cost), id in LOWERED_COST_IDS),
				"Вартість у руці · %s · %s" % [id, locale])
		await capture("card-costs-hand-" + locale)
		var counter: Control = hud.hand.get_child(2)
		var id := "lab_counterstrike"
		counter.show_card(id, ContentText.title("card", id), "", -1, Registry.get_card(id).effects, true)
		var badge: Panel = counter.get_node("Badge")
		var title: Label = counter.get_node("Name")
		check(badge.get_node("Return").visible and badge.get_theme_stylebox("panel") is StyleBoxFlat
			and is_equal_approx(badge.position.y, counter.normal_badge_y)
			and title.vertical_alignment == counter.title_vertical_alignment,
			"Підготовлена карта відновлює позначку повернення та вирівнювання назви · " + locale)
		run.phase = Phase.REWARD
		run.reward_source = "battle"
		for reward_id: String in hand_ids.slice(0, 4):
			run.reward_ids.assign([reward_id, "rest", "blade"])
			hud.render(run)
			var rewards: HBoxContainer = hud.decision_popup.rewards
			rewards.revealed_reward = reward_id
			hud.render(run)
			await frames()
			var reward_card: Control = rewards.get_child(0).get_child(0)
			check(card_price_fits(reward_card, int(Registry.get_card(reward_id).cost), reward_id in LOWERED_COST_IDS),
				"Вартість у відкритій нагороді · %s · %s" % [reward_id, locale])
			if reward_id == "lab_counterstrike":
				await capture("card-costs-reward-" + locale)
	Localization.apply_locale("uk")

func card_price_fits(card: Control, expected_cost: int, lowered := true) -> bool:
	var heading: Label = card.get_node("Name")
	var badge: Panel = card.get_node("Badge")
	var cost: Label = badge.get_node("Cost")
	var diamond: TextureRect = badge.get_node("Diamond")
	if not (badge.visible and diamond.visible and cost.visible and cost.text == str(expected_cost)
			and diamond.texture is AtlasTexture and diamond.texture.region == Rect2(40, 0, 20, 20)
			and heading.get_line_count() == heading.get_visible_line_count()):
		return false
	if not badge.get_theme_stylebox("panel") is StyleBoxEmpty:
		return false
	var cost_bounds := cost.get_character_bounds(0)
	cost_bounds.position += badge.position + cost.position
	var diamond_bounds := Rect2(badge.position + diamond.position, diamond.size)
	for index in heading.text.length():
		var bounds := heading.get_character_bounds(index)
		bounds.position += heading.position
		if bounds.has_area() and (bounds.intersects(cost_bounds) or bounds.intersects(diamond_bounds)):
			return false
	var title_rule: Control = card.get_node("TitleRule")
	var expected_offset := 8.0 if lowered else 0.0
	return is_equal_approx(badge.position.y - card.normal_badge_y, expected_offset) \
		and cost_bounds.merge(diamond_bounds).end.y <= title_rule.position.y

func verify_fortitude_oath_mark(locale: String) -> void:
	var card: Control = hud.get_node("Oath")
	var symbols: Control = card.get_node("Footer/IntentSymbols")
	var carry := int(run.oath.carry)
	var shield := {"icon": "block", "value": str(carry), "target": "hero", "tags": ["arrow"],
		"value_key": "effect.carry_limit"}
	var expected := ("до %d" if locale == "uk" else "up to %d") % carry
	check(inline_symbols_fit(card) and symbols.metrics == [shield]
		and symbols.metric_value(shield) == expected and card.scale.x < 1.0,
		"На малій карті клятви вміщуються щит, межа блоку та стрілка · " + locale)
	check(Localization.text("hud.oath_detail", {"block": carry}) in card.tooltip_text,
		"Підказка Клятви Стійкості пояснює умову про залишок енергії · " + locale)

func attack_mark_matches(card: Control, card_id: String, amount: String, text: String) -> bool:
	if card_id in HP_LOSS_ATTACK_IDS:
		var symbols: Control = card.get_node("Footer/IntentSymbols")
		var icon := "health" if card_id == "lab_deep_cut" else "damage"
		var target := "hero" if card_id == "lab_piercing_strike" else "enemy"
		var tags := ["clock", "×2", "crack"] if card_id == "lab_deep_cut" else ["crack"]
		return inline_symbols_fit(card) and symbols.metrics == [
			{"icon": "damage", "value": "4", "target": "", "tags": []},
			{"icon": icon, "value": amount, "target": target, "tags": tags},
		]
	var effects := card.get_node_or_null("Footer/Effects")
	if effects == null or effects.get_child_count() != 2:
		return false
	var cell: Control = effects.get_child(1)
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var value: Label = cell.get_node("Content/Metric/Value")
	var caption: Label = cell.get_node("Content/Caption")
	var bounds := value.get_global_rect().merge(caption.get_global_rect())
	var disruption := card_id == "lab_interrupting_strike"
	var icon_matches := icon.visible and icon.texture != null \
		and not icon.get_global_rect().intersects(value.get_global_rect())
	if disruption:
		var picture: Control = card.get_node("Picture")
		var damage: Control = effects.get_child(0)
		icon_matches = not icon.visible and icon.texture == null and marker(cell).is_empty() \
			and value.get_theme_color("font_color").is_equal_approx(Color("#f2a28b")) \
			and damage.get_node("Content/Metric/Icon").visible \
			and damage.get_node("Content/Metric/Value").text == "5" and is_equal_approx(picture.size.y, 83.0)
	else:
		bounds = bounds.merge(icon.get_global_rect())
	var target_matches := target_color_matches(cell, Color("#f2a28b"))
	var compact_value := not amount.ends_with("%") or value.get_theme_font_size("font_size") == 14
	var divider: VSeparator = cell.get_node("Divider")
	var divider_bounds := divider.get_global_rect()
	var first: Control = effects.get_child(0)
	return icon_matches and value.text == amount and caption.text == text and target_matches \
		and compact_value and caption.get_theme_constant("line_spacing") == -1 \
		and caption.get_visible_line_count() == caption.get_line_count() \
		and cell.get_global_rect().encloses(bounds) and (effects as Control).get_global_rect().encloses(bounds) \
		and divider.visible and first.get_global_rect().end.x <= divider_bounds.position.x \
		and divider_bounds.end.x <= cell.get_global_rect().position.x

func target_color_matches(cell: Control, expected_color: Color) -> bool:
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var caption: Label = cell.get_node("Content/Caption")
	return icon.self_modulate.is_equal_approx(expected_color) \
		and caption.get_theme_color("font_color").is_equal_approx(expected_color)

func verify_corner_conditions() -> void:
	const Card := preload("res://game/ui/CardView.tscn")
	const HERO_IDS := ["oath_strike", "lunge"]
	const INTENTS := [["enemy_catacomb_whisper", 0, true], ["enemy_catacomb_whisper", 2, true]]
	var card := Card.instantiate() as Control
	hud.add_child(card)
	for locale in Localization.LOCALES:
		Localization.apply_locale(locale)
		for id: String in HERO_IDS:
			var title := ContentText.title("card", id)
			card.show_card(id, title, "", int(Registry.get_card(id).cost))
			await frames()
			check(question_in_corner(card), "Знак питання біля меча на карті %s (%s)" % [title, locale])
		for entry in INTENTS:
			var action: Dictionary = Registry.get_enemy(entry[0]).actions[entry[1]]
			var title := ContentText.intent(entry[0], entry[1])
			card.show_card(entry[0], title, "", -1, EnemyIntent.snapshot(action, 0, false, entry[2]))
			await frames()
			check(question_in_corner(card), "Знак питання біля Скверни в намірі %s (%s)" % [title, locale])
		var title := ContentText.title("card", "guarded_step")
		card.show_card("guarded_step", title, "", 1)
		await frames()
		var footer: Control = card.get_node("Footer")
		check(guarded_step_labels_fit(footer.get_node("Effects").get_child(-1), footer),
			"Вартовий Крок показує стрілку біля +1 і знак питання біля умови (%s)" % locale)
	card.free()
	Localization.apply_locale("uk")

func guarded_step_labels_fit(cell: Control, footer: Control) -> bool:
	var icon: Control = cell.get_node("Content/Metric/Icon")
	var value: Label = cell.get_node("Content/Metric/Value")
	var clock: Label = cell.get_node("Content/Metric/Clock")
	var question: Label = cell.get_node("Content/Condition/Question")
	var condition: Label = cell.get_node("Content/Condition/Caption")
	var divider: Control = cell.get_node("Divider")
	var bounds := footer.get_global_rect().grow(0.05)
	var clock_bounds := clock.get_global_rect()
	var question_bounds := question.get_global_rect()
	return value.text == "+1" and clock.is_visible_in_tree() and clock.text == "→" \
		and clock_bounds.position.x >= value.get_global_rect().end.x and bounds.encloses(clock_bounds) \
		and question.is_visible_in_tree() and question.text == "?" and condition.text == Localization.text("effect.no_attacks") \
		and question_bounds.end.x <= condition.get_global_rect().position.x \
		and question_bounds.position.y >= icon.get_global_rect().end.y - 1.1 \
		and bounds.encloses(question_bounds) and bounds.encloses(condition.get_global_rect()) \
		and not divider.get_global_rect().intersects(question_bounds) \
		and not cell.get_node("Content/BadgeStrip").visible and not cell.get_node("Content/Caption").visible

func question_in_corner(card: Control) -> bool:
	var row: Control = card.get_node("Footer/Effects")
	if row.get_child_count() < 2:
		return false
	var cell: Control = row.get_child(-1)
	var icon: TextureRect = cell.get_node("Content/Metric/Icon")
	var corner: Label = icon.get_node("CornerMarker")
	var divider: Control = cell.get_node("Divider")
	var bounds := corner.get_global_rect()
	return corner.is_visible_in_tree() and corner.text == "?" and corner.position.is_equal_approx(Vector2.ZERO) \
		and icon.get_global_rect().encloses(bounds) and not divider.get_global_rect().intersects(bounds) \
		and not cell.get_node("Content/BadgeStrip").visible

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
	check(hud.info.text == Localization.text("hud.rolling") and run.notices.size() == 1
		and hud.journal.entry_cleansing == run.notices,
		"Під час кидка очищення від нагороди є в журналі без банера")
	run.face = 1
	run.finish_roll(run.roll_id)
	hud.render(run)
	var mulligan_hint := Localization.quantity("hud.mulligan_hint", run.battle.mulligan_free, {"hp": run.battle.mulligan_hp_cost})
	check(run.phase == Phase.MULLIGAN and hud.info.text == mulligan_hint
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
		var picture: TextureRect = counter.get_node("Picture")
		var crop := picture.texture as AtlasTexture
		check(crop != null and crop.atlas == CatacombArt.texture("lab_counterstrike")
			and picture.size == Vector2(99, 73) and crop.region == Rect2(0, 8, 396, 292)
			and not (strike.get_node("Picture").texture is AtlasTexture),
			"Контрудар опущено на 3 пікселі лише в рамці цієї карти · рука на %d карт" % count)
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
			check(card_price_fits(counter, 1),
				"Вартість Контрудару після перемикання мови · %d карт · %s" % [count, locale])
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

func verify_vow_attack_bonus() -> void:
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_rotting_guard")
		run.face = 1
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		run.battle.deck.hand.assign(["vow", "strike", "lab_counterstrike"])
		screen.refresh()
		await frames()
		var vow: Control = hud.hand.get_child(0)
		var caption: Label = vow.get_node("Footer/Effects").get_child(1).get_node("Content/Caption")
		check(caption.text == ("наступна\nатака" if locale == "uk" else "next\nattack")
			and caption.get_line_count() == 2 and caption.get_visible_line_count() == 2
			and vow.get_node("Footer").get_global_rect().encloses(caption.get_global_rect()),
			"Повний підпис про наступну атаку вміщується на Обітниці · " + locale)
		run.command("card", 0, run.revision)
		run.command("card", 0, run.revision)
		screen.refresh()
		await frames()
		var strike: Control = hud.arena.staged[1]
		var gold: Control = strike.get_node("Forecast/Metrics/Empower")
		var bonus: Label = gold.get_node("Value")
		check(not hud.tutorial_effects.visible and hud.tutorial_effects.exchange == null,
			"У звичайному бою зі Сторожем ефекти навчання вимкнено · " + locale)
		check(strike.get_node("Forecast/Metrics/Damage").text == "→ 9 HP"
			and gold.is_visible_in_tree() and bonus.text == "+3"
			and bonus.get_theme_color("font_color").is_equal_approx(Color("#e9cb7e"))
			and not hud.arena.staged[0].get_node("Forecast/Metrics/Empower").visible,
			"Обітниця перед Ударом активує золотий бонус лише біля Удару · " + locale)
		await capture("vow-before-strike-" + locale)
		run.command("undo", 0, run.revision)
		run.command("card", 1, run.revision)
		screen.refresh()
		await frames()
		strike = hud.arena.staged[0]
		check(strike.get_node("Forecast/Metrics/Damage").text == "→ 6 HP"
			and not strike.get_node("Forecast/Metrics/Empower").visible
			and not hud.arena.staged[1].get_node("Forecast/Metrics/Empower").visible,
			"Після зміни черги попередня атака показує 6 без бонусу · " + locale)
		await capture("vow-after-strike-" + locale)
		run.command("card", 0, run.revision)
		screen.refresh()
		await frames()
		var counter: Control = hud.arena.staged[2]
		var forecast: Control = counter.get_node("Forecast")
		check(forecast.get_node("Metrics/Empower").is_visible_in_tree()
			and forecast.get_node("Metrics/Block").is_visible_in_tree()
			and forecast.size.x <= counter.size.x
			and forecast.get_global_rect().end.y < hud.card_summary.get_global_rect().position.y,
			"Бонус і блок одночасно вміщуються у прогнозі Контрудару · " + locale)
		await capture("vow-before-counterstrike-" + locale)
	Localization.apply_locale("uk")

func verify_conditional_attack_forecasts() -> void:
	const CASES := [
		["lunge-active", ["lunge", "strike"], 0, 4, 4, 3, "vs_block"],
		["lunge-inactive", ["strike", "lunge"], 1, 4, 5, 0, "vs_block"],
		["oath-active", ["defend", "oath_strike"], 1, 0, 11, 5, "oath_block"],
		["oath-inactive", ["oath_strike", "defend"], 0, 0, 6, 0, "oath_block"],
		["lunge-with-vow", ["vow", "lunge"], 1, 4, 7, 6, "vs_block"],
		["oath-with-vow", ["vow", "oath_strike"], 1, 0, 14, 8, "oath_block"],
	]
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		for entry: Array in CASES:
			run.start(19, "hardcore")
			run.encounter("enemy_rotting_guard")
			run.face = 1
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			run.battle.block = entry[3]
			run.battle.deck.hand.assign(entry[1])
			for unused in entry[1]:
				run.command("card", 0, run.revision)
			screen.refresh()
			await frames()
			var card: Control = hud.arena.staged[entry[2]]
			var forecast: Control = card.get_node("Forecast")
			var gold: Control = forecast.get_node("Metrics/Empower")
			var amount: Label = gold.get_node("Value")
			var damage: Label = forecast.get_node("Metrics/Damage")
			var bonus: int = entry[5]
			check(damage.text == "→ %d HP" % entry[4] and gold.is_visible_in_tree() == (bonus > 0)
				and (bonus == 0 or (amount.text == "+%d" % bonus
					and amount.get_theme_color("font_color").is_equal_approx(Color("#e9cb7e"))
					and forecast.get_global_rect().encloses(gold.get_global_rect()))),
				"Прогноз показує фактичну втрату HP і суму застосованих бонусів · %s · %s" % [entry[0], locale])
			if entry[1][0] == "vow":
				var title := ContentText.title("card", entry[1][1])
				var label := Localization.text("journal.damage_" + entry[6], {"card": title, "amount": "+%d" % (bonus - 3)})
				var from_vow := Localization.text("journal.damage_empower", {"card": title, "amount": "+3"})
				check(label in card.tooltip_text and from_vow in card.tooltip_text,
					"Підказка називає джерела обох бонусів · %s · %s" % [entry[0], locale])
			else:
				await capture("conditional-%s-%s" % [entry[0], locale])
	Localization.apply_locale("uk")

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
		and attack_mark_matches(interruption, "lab_interrupting_strike", "×", "Підготовка"), "Зрив замаху показує шкоду й зрив українською")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check("5 damage" in interruption.tooltip_text and "existing enemy preparation even through block" in interruption.tooltip_text
		and attack_mark_matches(interruption, "lab_interrupting_strike", "×", "Preparation"), "Зрив замаху показує шкоду й зрив англійською")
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
	check("Гниття плоті" in hud.hero_effects.tooltip_text and "діє в поточному обміні" in hud.hero_effects.tooltip_text
		and "Тривалість: 2 тики" in hud.hero_effects.tooltip_text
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
	check(not vow_effect.get_node("Content/BadgeStrip/Badges/Marker").visible
		and vow_effect.get_node("Content/Caption").text == "наступна\nатака"
		and "після Обітниці в цьому ж ході" in vow.tooltip_text, "Обітниця пояснює бонус цього ходу без годинника")
	check(target_color_matches(vow_effect, Color("#a6ceff"))
		and not vow_effect.get_node("Content/BadgeStrip").visible,
		"Обітниця показує блакитну піктограму ефекту на героя без додаткового значка")
	check(step_effect.get_node("Content/Metric/Clock").visible, "Відкладена енергія лишає позначку часу")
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
		and hud.arena.staged[0].get_node("Footer/Effects").get_child(1).get_node("Content/Caption").text == "next\nattack",
		"Англійська карта вказує наступну атаку, а підказка пояснює межі ходу")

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
	check("5 блоку" in restrained.tooltip_text and "рівно одну карту атаки" in restrained.tooltip_text,
		"Підказка Стриманого Кроку вказує блок і точну умову")
	verify_draw_card_marks(restrained, retreat, dark, "1 карта атаки")
	await capture("card-bonuses-uk")
	Localization.apply_locale("en")
	hud.relocalize_battle()
	await frames()
	check("hero has at least 1 block just before this attack" in oath_hit.tooltip_text, "Умова Клятвеного Удару англійською")
	check("5 block" in restrained.tooltip_text and "exactly one attack card" in restrained.tooltip_text,
		"Стриманий Крок показує точну умову англійською")
	verify_draw_card_marks(restrained, retreat, dark, "1 attack card")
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

func verify_draw_card_marks(restrained: Control, retreat: Control, dark: Control, condition: String) -> void:
	var restrained_marks: Control = restrained.get_node("Footer/IntentSymbols")
	var retreat_marks: Control = retreat.get_node("Footer/IntentSymbols")
	var dark_marks: Control = dark.get_node("Footer/IntentSymbols")
	var draw_two := {"icon": "draw", "value": "+2", "target": "hero", "tags": ["arrow"]}
	check(inline_symbols_fit(restrained) and restrained_marks.metrics == [
		{"icon": "block", "value": "5", "target": "hero", "tags": []},
		{"icon": "draw", "value": "+1", "target": "hero", "tags": ["arrow"], "condition_key": "effect.one_attack"},
	] and restrained_marks.condition_caption(restrained_marks.metrics[1]) == condition,
		"Стриманий Крок показує стрілку й умову про карту атаки · " + condition)
	check(inline_symbols_fit(retreat) and retreat_marks.metrics == [
		{"icon": "block", "value": "3", "target": "hero", "tags": []}, draw_two,
	], "Крок Назад показує блок і дві карти наступного ходу · " + condition)
	check(inline_symbols_fit(dark) and dark_marks.metrics == [
		draw_two, {"icon": "corruption", "value": "+1", "target": "hero", "tags": []},
	], "Темна Рішучість відділяє добір наступного ходу від негайної Скверни · " + condition)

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
	var symbols: Control = hud.intent_card.get_node("Footer/IntentSymbols")
	var metric: Dictionary = symbols.metrics[0]
	check(int(fight.intent.block) == 6 and metric.icon == "block" and metric.value == "3" and metric.tags == ["arrow"],
		"Карта наміру показує 3 майбутнього блоку після порушення стійки")
	var planned: Control = hud.enemy_statuses.get_node("Content/Row/Metrics").get_child(0)
	check(planned.get_node("Content/Metric/Value").text == "3" and marker(planned) == "◷",
		"Індикатор біля портрета ворога теж показує 3 майбутнього блоку")
	await capture("broken-stance-intent")

func inline_symbols_fit(card: Control) -> bool:
	var symbols: Control = card.get_node("Footer/IntentSymbols")
	var footer: Control = card.get_node("Footer")
	var picture: Control = card.get_node("Picture")
	return symbols.is_visible_in_tree() and symbols.markers_beside_values() and symbols.contents_fit() \
		and footer.get_global_rect().encloses(symbols.get_global_rect()) \
		and is_equal_approx(footer.size.y, 33.0) and is_equal_approx(picture.size.y, 83.0)

func verify_enemy_intent_cards() -> void:
	var cases := [
		["enemy_bone_hound", 3, "energy", "−1", "hero", ["arrow", "crack"], 2],
		["enemy_bone_hound", 4, "damage", "+3", "enemy", ["arrow", "1"], 2],
		["enemy_bone_priest", 4, "health", "−3", "hero", ["×2"], 2, "effect.after_attack"],
		["enemy_catacomb_whisper", 5, "health", "−3", "hero", ["×2"], 3, "effect.next_turn"],
		["enemy_fallen_acolyte", 5, "damage", "−20%", "hero", ["clock", "2"], 2],
		["enemy_forgotten_slave", 5, "block", "−25%", "hero", ["clock", "2", "crack"], 2],
		["enemy_rotting_guard", 4, "damage", "+4", "enemy", ["arrow", "1"], 2],
		["enemy_bone_hound", 5, "block", "2", "enemy", ["arrow"], 2],
		["enemy_bone_priest", 2, "block", "3", "enemy", ["arrow"], 2],
		["enemy_catacomb_whisper", 4, "block", "6", "enemy", ["arrow"], 1],
		["enemy_fallen_acolyte", 2, "block", "4", "enemy", ["arrow"], 2],
		["enemy_fallen_acolyte", 4, "block", "8", "enemy", ["arrow"], 1],
		["enemy_forgotten_slave", 4, "block", "6", "enemy", ["arrow"], 1],
		["enemy_rotting_guard", 2, "block", "2", "enemy", ["arrow"], 2],
	]
	for locale in Localization.LOCALES:
		Localization.apply_locale(locale)
		for entry in cases:
			run.encounter(entry[0])
			run.face = entry[1]
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			screen.refresh()
			await frames()
			var card: Control = hud.intent_card
			var symbols: Control = card.get_node("Footer/IntentSymbols")
			var text_row: Control = card.get_node("Footer/Effects")
			var title := ContentText.intent(entry[0], entry[1] - 1)
			if not check(symbols.is_visible_in_tree() and symbols.metrics.size() == entry[6]
					and text_row.get_child_count() == 0,
					"Карта %s показує всі показники символами (%s)" % [title, locale]):
				continue
			var effect: Dictionary = symbols.metrics.back()
			check(effect.icon == entry[2] and effect.value == entry[3]
				and effect.target == entry[4] and effect.tags == entry[5],
				"Піктограма, значення, ціль і додаткові позначки відповідають наміру %s (%s)" % [title, locale])
			var footer: Control = card.get_node("Footer")
			check(symbols.contents_fit() and footer.get_global_rect().encloses(symbols.get_global_rect()),
				"Усі знаки вміщуються в плашці карти %s (%s)" % [title, locale])
			var is_battle_stance: bool = entry[0] == "enemy_rotting_guard" and entry[1] == 4
			var inline_block: bool = effect.icon == "block" and effect.tags == ["arrow"]
			var timed_rot: bool = entry.size() == 8
			check(symbols.markers_beside_values() == (is_battle_stance or inline_block or timed_rot),
				"Стрілки й повторення стоять поруч із відповідними числами · %s (%s)" % [title, locale])
			if timed_rot:
				var block: Dictionary = symbols.metrics[entry[6] - 2]
				var timing: String = effect.get("caption_key", "")
				check(inline_symbols_fit(card) and block.icon == "block" and block.tags.is_empty()
					and block.get("lower_tags", []) == ["arrow"] and timing == entry[7]
					and Localization.text(timing) != timing,
					"Гниття має окреме читабельне уточнення часу й позначку двох тиків · %s (%s)" % [title, locale])
				await capture("flesh-rot-%s-%s" % [entry[0], locale])
			if inline_block:
				var correct_damage: bool = entry[6] == 1 or (symbols.metrics[0].icon == "damage"
					and symbols.metrics[0].value == EnemyIntent.damage_text(run.battle.announced_response()))
				check(inline_symbols_fit(card) and correct_damage,
					"Блок і шкода вміщуються в один рядок із повною ілюстрацією · %s (%s)" % [title, locale])
				if entry[0] == "enemy_fallen_acolyte":
					await capture("compact-intent-%d-%s" % [entry[1], locale])
		run.encounter("enemy_rotting_guard")
		run.face = 1
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		screen.refresh()
		await frames()
		var symbols: Control = hud.intent_card.get_node("Footer/IntentSymbols")
		var text_row: Control = hud.intent_card.get_node("Footer/Effects")
		check(not symbols.visible and text_row.get_child_count() == 1,
			"Звичайний намір знову використовує штатний показник шкоди (%s)" % locale)

func verify_acolyte_damage_marks() -> void:
	const ACOLYTE := "enemy_fallen_acolyte"
	const DAMAGE_VALUES := [["8", "10"], ["6", "8"], ["11", "15"]]
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		for slot in DAMAGE_VALUES.size():
			run.hero.hp = run.hero.hp_max
			run.encounter(ACOLYTE)
			run.face = slot + 1
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			screen.refresh()
			await frames()
			var card: Control = hud.intent_card
			var symbols: Control = card.get_node("Footer/IntentSymbols")
			var title := ContentText.intent(ACOLYTE, slot)
			var base_value: String = DAMAGE_VALUES[slot][0]
			var empowered_value: String = DAMAGE_VALUES[slot][1]
			var fight := run.battle
			var base: Dictionary = symbols.metrics[0] if symbols.visible else {}
			var text_row: Control = card.get_node("Footer/Effects")
			var value: String = base.value if symbols.visible else text_row.get_child(0).get_node("Content/Metric/Value").text
			check(not fight.intent.get("empowered", false) and value == base_value and base.get("tags", []).is_empty(),
				"Базова шкода без позначки · %s · %s" % [title, locale])
			fight.end_turn()
			fight.begin_turn(slot)
			screen.refresh()
			await frames()
			var expected: Array[Dictionary] = [{"icon": "damage", "value": empowered_value, "target": "", "tags": ["↑"]}]
			if slot == 1:
				expected.append({"icon": "block", "value": "4", "target": "enemy", "tags": ["arrow"]})
			check(fight.intent.get("empowered", false) and inline_symbols_fit(card) and symbols.metrics == expected,
				"Поточна шкода й золота стрілка вміщуються без зменшення ілюстрації · %s · %s" % [title, locale])
			check(Localization.text("intent.acolyte", {"base": base_value, "damage": empowered_value}) in card.tooltip_text,
				"Підказка пояснює причину посилення · %s · %s" % [title, locale])
			await capture("acolyte-empowered-%d-%s" % [slot, locale])
			if slot == 0:
				fight.deck.hand.assign(["strike"])
				run.command("card", 0, run.revision)
				fight.end_turn()
				fight.begin_turn(slot)
				screen.refresh()
				await frames()
				check(not symbols.visible and not fight.intent.get("empowered", false),
					"Після атаки героя позначка посилення зникає · " + locale)
	Localization.apply_locale("uk")

func verify_priest_damage_marks() -> void:
	const PRIEST := "enemy_bone_priest"
	const SLOTS := [2, 4]
	const BASE_DAMAGE := ["14", "2×5"]
	const EMPOWERED_DAMAGE := ["18", "2×6"]
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		for index in SLOTS.size():
			var slot: int = SLOTS[index]
			run.hero.hp = run.hero.hp_max
			run.encounter(PRIEST)
			run.face = slot + 1
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			screen.refresh()
			await frames()
			var card: Control = hud.intent_card
			var symbols: Control = card.get_node("Footer/IntentSymbols")
			var effects: Control = card.get_node("Footer/Effects")
			var title := ContentText.intent(PRIEST, slot)
			check(not symbols.visible and effects.get_child_count() == 1
				and effects.get_child(0).get_node("Content/Metric/Value").text == BASE_DAMAGE[index],
				"Фаза I показує базову шкоду без стрілки й Скверни · %s · %s" % [title, locale])
			await capture("priest-intent-%d-phase-i-%s" % [slot, locale])
			var fight := run.battle
			fight.damage_enemy_hp(fight.hp)
			screen.refresh()
			await frames()
			check(not fight.seal and fight.intent.announced_phase == "I" and not symbols.visible,
				"Злам печатки не змінює вже оголошений намір · %s · %s" % [title, locale])
			fight.end_turn()
			fight.begin_turn(slot)
			screen.refresh()
			await frames()
			var expected: Array[Dictionary] = [
				{"icon": "damage", "value": EMPOWERED_DAMAGE[index], "target": "", "tags": ["↑"]},
			]
			if index == 0:
				expected.append({"icon": "corruption", "value": "+1", "target": "hero", "tags": ["?"]})
			check(inline_symbols_fit(card) and symbols.metrics == expected,
				"Фаза II показує посилену шкоду й умовну Скверну в межах плашки · %s · %s" % [title, locale])
			check(Localization.text("intent.locked_phase", {"phase": "II"}) in card.tooltip_text,
				"Підказка підтверджує фазу наміру · %s · %s" % [title, locale])
			if index == 0:
				check(Localization.text("intent.blight_survive", {"count": 1}) in card.tooltip_text,
					"Підказка зберігає умову отримання Скверни · " + locale)
			await capture("priest-intent-%d-phase-ii-%s" % [slot, locale])
	Localization.apply_locale("uk")

func verify_infected_whisper_states() -> void:
	const WHISPER := "enemy_catacomb_whisper"
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		for first_face in [1, 3]:
			run.hero.hp = run.hero.hp_max
			run.encounter(WHISPER)
			run.face = first_face
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			var fight := run.battle
			var card: Control = hud.intent_card
			var symbols: Control = card.get_node("Footer/IntentSymbols")
			var survived := Localization.text("intent.blight_survive", {"count": 1})
			var protection := Localization.text("status.whisper")
			if first_face == 1:
				screen.refresh()
				await frames()
				check(inline_symbols_fit(card) and symbols.metrics == [
					{"icon": "damage", "value": "6", "target": "", "tags": []},
				] and protection in card.tooltip_text and survived in card.tooltip_text,
					"Шепіт з активним захистом показує лише шкоду й пояснює умову в підказці · " + locale)
				await capture("infected-whisper-protected-" + locale)
				run.hero.block = 6
			fight.end_turn()
			check(not fight.ignore_corruption and fight.turn_history.back().enemy_action_corruption_gained == (0 if first_face == 1 else 1),
				"Захист витрачається від наміру %d · %s" % [first_face, locale])
			fight.begin_turn(0)
			run.face = 1
			screen.refresh()
			await frames()
			check(inline_symbols_fit(card) and symbols.metrics == [
				{"icon": "damage", "value": "6", "target": "", "tags": []},
				{"icon": "corruption", "value": "+1", "target": "hero", "tags": []},
			] and survived in card.tooltip_text and protection not in card.tooltip_text,
				"Шепіт після витрати захисту показує +1 з умовою виживання в підказці · " + locale)
			if first_face == 1:
				await capture("infected-whisper-unprotected-" + locale)
	Localization.apply_locale("uk")

func verify_rot_wave_states() -> void:
	const ROT_WAVE_FACE := 3
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_catacomb_whisper")
		run.face = ROT_WAVE_FACE
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		var fight := run.battle
		var card: Control = hud.intent_card
		var symbols: Control = card.get_node("Footer/IntentSymbols")
		var protection := Localization.text("status.whisper")
		var partial_blight := Localization.text("intent.blight_hit", {"count": 1})
		var full_blight := Localization.text("intent.blight_hit", {"count": 2})
		screen.refresh()
		await frames()
		check(inline_symbols_fit(card) and symbols.metrics == [
			{"icon": "damage", "value": "9", "target": "", "tags": []},
			{"icon": "corruption", "value": "+1", "target": "hero", "tags": ["crack"]},
		] and protection in card.tooltip_text and partial_blight in card.tooltip_text
			and full_blight not in card.tooltip_text and int(fight.intent.corruption_on_hit) == 2,
			"Хвиля гниття показує +1 при пробитті, поки захист готовий · " + locale)
		await capture("rot-wave-protected-" + locale)
		run.hero.block = 9
		fight.end_turn()
		check(fight.ignore_corruption and fight.turn_history.back().enemy_action_corruption_gained == 0,
			"Повний блок не витрачає захист і не додає Скверни · " + locale)
		fight.begin_turn(ROT_WAVE_FACE - 1)
		fight.end_turn()
		check(not fight.ignore_corruption and fight.turn_history.back().enemy_action_corruption_gained == 1,
			"При втраті HP перша Хвиля гниття додає 1 карту Скверни · " + locale)
		fight.begin_turn(ROT_WAVE_FACE - 1)
		screen.refresh()
		await frames()
		check(inline_symbols_fit(card) and symbols.metrics == [
			{"icon": "damage", "value": "9", "target": "", "tags": []},
			{"icon": "corruption", "value": "+2", "target": "hero", "tags": ["crack"]},
		] and full_blight in card.tooltip_text and protection not in card.tooltip_text,
			"Хвиля гниття показує +2 при пробитті після витрати захисту · " + locale)
		await capture("rot-wave-unprotected-" + locale)
		fight.end_turn()
		check(fight.turn_history.back().enemy_action_corruption_gained == 2,
			"Наступна Хвиля гниття при втраті HP додає 2 карти Скверни · " + locale)
	Localization.apply_locale("uk")

func verify_frenzied_assault_hits() -> void:
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_forgotten_slave")
		run.face = 3
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		screen.refresh()
		await frames()
		var card: Control = hud.intent_card
		var symbols: Control = card.get_node("Footer/IntentSymbols")
		var shield := {"icon": "block", "value": "½", "target": "hero", "tags": []}
		check(inline_symbols_fit(card) and symbols.metrics == [
			{"icon": "damage", "value": "6", "target": "", "tags": []},
			{"icon": "damage", "value": "6", "target": "", "tags": [], "secondary": shield},
		] and Localization.text("intent.breach") in card.tooltip_text,
			"Шалений напад показує два окремі удари та щит під другим · " + locale)
		await capture("frenzied-assault-" + locale)
		var fight := run.battle
		fight.first_hit_reduction = 2
		fight.begin_turn(2)
		screen.refresh()
		await frames()
		check(inline_symbols_fit(card) and symbols.metrics == [
			{"icon": "damage", "value": "4", "target": "", "tags": []},
			{"icon": "damage", "value": "6", "target": "", "tags": [], "secondary": shield},
		], "Зменшення першого удару відображається лише на першому мечі · " + locale)
		await capture("frenzied-assault-first-hit-reduced-" + locale)
	Localization.apply_locale("uk")

func verify_uneven_double_hits() -> void:
	const CASES := [
		["enemy_bone_hound", 0, 7, false, "bite"],
		["enemy_rotting_guard", 4, 4, false, "strike"],
		["enemy_bone_priest", 4, 5, false, "curse"],
		["enemy_bone_priest", 4, 6, true, "curse-phase-ii"],
	]
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		for entry: Array in CASES:
			run.start(19, "hardcore")
			run.encounter(entry[0])
			run.face = int(entry[1]) + 1
			run.finish_roll(run.roll_id)
			run.command("keep", [], run.revision)
			var fight := run.battle
			if entry[3]:
				fight.damage_enemy_hp(fight.hp)
				fight.begin_turn(entry[1])
			screen.refresh()
			await frames()
			var card: Control = hud.intent_card
			var symbols: Control = card.get_node("Footer/IntentSymbols")
			var full_hit: int = entry[2]
			var tags := ["↑"] if entry[3] else []
			var equal := {"icon": "damage", "value": "2×%d" % full_hit, "target": "", "tags": tags}
			var effects: Control = card.get_node("Footer/Effects")
			var single_badge: bool = effects.get_child_count() == 1 and effects.get_child(0).get_node("Content/Metric/Value").text == equal.value
			check((symbols.visible and symbols.metrics == [equal]) if entry[3] else (not symbols.visible and single_badge),
				"Однакові удари лишають компактне 2× · %s · %s" % [entry[4], locale])
			fight.first_hit_reduction = 2
			fight.begin_turn(entry[1])
			screen.refresh()
			await frames()
			check(inline_symbols_fit(card) and symbols.metrics == [
				{"icon": "damage", "value": str(full_hit - 2), "target": "", "tags": tags},
				{"icon": "damage", "value": str(full_hit), "target": "", "tags": tags},
			], "Окремі значення нерівних ударів і позначки посилення вміщуються на карті · %s · %s" % [entry[4], locale])
			await capture("uneven-%s-%s" % [entry[4], locale])
	Localization.apply_locale("uk")

func verify_endurance_and_blight_labels() -> void:
	const Catalog := preload("res://game/ui/menu/HelpCardContent.gd")
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_rotting_guard")
		run.face = 1
		run.finish_roll(run.roll_id)
		run.command("keep", [], run.revision)
		run.battle.deck.hand.assign(["corruption", "strike", "defend"])
		screen.refresh()
		await frames()
		var blight: Button = hud.hand.get_child(0)
		var footer: Control = blight.get_node("Footer")
		var caption: Label = footer.get_node("Effects").get_child(0).get_node("Content/Caption")
		var blight_label := "не розігрується" if locale == "uk" else "cannot be played"
		check(blight.disabled and caption.text == blight_label
			and footer.get_global_rect().encloses(caption.get_global_rect())
			and ContentText.field("card", "corruption", "tooltip") in blight.tooltip_text,
			"Скверна пояснює, що її не можна розіграти, і має підказку про заміну · " + locale)
		await capture("blight-hand-" + locale)
		run.phase = Phase.REWARD
		run.reward_source = "battle"
		run.reward_ids.assign(["endurance_mark", "blade", "rest"])
		screen.refresh()
		var popup = hud.decision_popup
		popup.rewards.revealed_reward = "endurance_mark"
		screen.refresh()
		await frames()
		var mark: Control = popup.rewards.get_child(0).get_child(0)
		var mark_footer: Control = mark.get_node("Footer")
		var effect: Control = mark_footer.get_node("Effects").get_child(0)
		var icon: TextureRect = effect.get_node("Content/Metric/Icon")
		var text: Label = effect.get_node("Content/Caption")
		var expected := "перший удар ворога\nу кожному бою" if locale == "uk" else "enemy’s first hit\neach battle"
		check(effect.get_node("Content/Metric/Value").text == "−2"
			and icon.texture is AtlasTexture and icon.texture.region.position.x == 0
			and icon.self_modulate.is_equal_approx(Color("#f2a28b"))
			and text.text == expected and text.get_visible_line_count() == 2
			and mark_footer.get_global_rect().encloses(text.get_global_rect()),
			"Знак Витримки показує зменшення шкоди першого удару ворога в кожному бою · " + locale)
		var detail := Localization.text("choice.first_hit", {"damage": 2})
		check(detail in popup.reward_description.text
			and Catalog.reward("endurance_mark", run.profile).effect == detail,
			"Опис нагороди й каталог показують ціле число та згадують блок · " + locale)
		await capture("endurance-reward-" + locale)
	Localization.apply_locale("uk")

func verify_potion_labels() -> void:
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.phase = Phase.REWARD
		run.reward_source = "battle"
		for id: String in ["rest", "bitter_potion"]:
			run.reward_ids.assign([id, "blade", "endurance_mark"])
			screen.refresh()
			hud.decision_popup.rewards.revealed_reward = id
			for missing_hp: int in [0, 3, 12]:
				run.hero.hp = run.hero.hp_max - missing_hp
				screen.refresh()
				await frames()
				verify_potion_face(id, locale, missing_hp)
				if missing_hp < 12:
					await capture("%s-%d-hp-missing-%s" % [id, missing_hp, locale])
	Localization.apply_locale("uk")

func verify_potion_face(id: String, locale: String, missing_hp: int) -> void:
	var card: Control = hud.decision_popup.rewards.get_child(0).get_child(0)
	var footer: Control = card.get_node("Footer")
	var metrics: Control = footer.get_node("Effects")
	var has_blight := id == "bitter_potion"
	var healing: Control = metrics.get_child(1 if has_blight else 0)
	var value: Label = healing.get_node("Content/Metric/Value")
	var caption: Label = healing.get_node("Content/Caption")
	var expected_healing := mini(10 if has_blight else 5, missing_hp)
	var expected_caption := "HP повне" if locale == "uk" else "Full HP"
	var context := "%s · %s · втрачено %d HP" % [id, locale, missing_hp]
	check(value.visible and value.text == "+%d" % expected_healing, "Фактичне лікування · " + context)
	check(caption.visible == (missing_hp == 0) and (not caption.visible
		or (caption.text == expected_caption and footer.get_global_rect().encloses(caption.get_global_rect())
			and healing.get_global_rect().encloses(caption.get_global_rect()))),
		"Пояснення повного HP вміщується на карті · " + context)
	if has_blight:
		var blight: Label = metrics.get_child(0).get_node("Content/Metric/Value")
		var divider: Control = healing.get_node("Divider")
		check(blight.is_visible_in_tree() and blight.text == "+1" and divider.is_visible_in_tree()
			and (not caption.visible or divider.get_global_rect().end.x <= caption.get_global_rect().position.x),
			"Видно +1 Скверни та розділювач · " + context)

func verify_card_art_and_mulligan_banner() -> void:
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		run.start(19, "hardcore")
		run.encounter("enemy_rotting_guard")
		run.face = 1
		run.finish_roll(run.roll_id)
		screen.refresh()
		await frames()
		var banner: Control = hud.message_stone
		var info: Control = hud.info
		var message_bounds := banner.get_global_rect()
		check(banner.is_visible_in_tree() and message_bounds.is_equal_approx(Rect2(310.0, 123.32, 660.0, 69.6))
			and banner.get_global_rect().encloses(info.get_global_rect())
			and is_equal_approx(info.get_global_rect().get_center().y, message_bounds.get_center().y)
			and hud.info.get_visible_line_count() == hud.info.get_line_count(),
			"Дворядкова підказка стартової руки повністю вміщується в погодженій рамці · " + locale)
		run.command("keep", [], run.revision)
		run.battle.deck.hand.assign(["vow", "defend"])
		screen.refresh()
		await frames()
		check(banner.is_visible_in_tree() and banner.get_global_rect().is_equal_approx(message_bounds)
			and hud.info.text == Localization.text("hud.turn"),
			"Підказка ходу лишається в рамці стартової руки · " + locale)
		var vow: Control = hud.hand.get_child(0)
		var caption: Label = vow.get_node("Footer/Effects").get_child(1).get_node("Content/Caption")
		var guard_art: TextureRect = hud.hand.get_child(1).get_node("Picture")
		check(verify_full_art_card(vow, 86.0) and caption.get_visible_line_count() == 2
			and vow.get_node("Footer").get_global_rect().encloses(caption.get_global_rect())
			and guard_art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,
			"Повна ілюстрація Обітниці та її підпис поміщаються, макет Захисту збережено · " + locale)
		run.phase = Phase.REWARD
		run.reward_source = "battle"
		run.reward_ids.assign(["rest", "blade", "endurance_mark"])
		screen.refresh()
		hud.decision_popup.rewards.revealed_reward = "rest"
		for missing_hp in [4, 0]:
			run.hero.hp = run.hero.hp_max - missing_hp
			screen.refresh()
			await frames()
			var potion: Control = hud.decision_popup.rewards.get_child(0).get_child(0)
			var footer: Control = potion.get_node("Footer")
			var heal: Control = footer.get_node("Effects").get_child(0)
			var heal_caption: Label = heal.get_node("Content/Caption")
			var value: Label = heal.get_node("Content/Metric/Value")
			check(verify_full_art_card(potion, 105.0 if missing_hp > 0 else 95.0)
				and value.text == "+%d" % missing_hp and footer.get_global_rect().encloses(value.get_global_rect())
				and heal_caption.visible == (missing_hp == 0)
				and (not heal_caption.visible or footer.get_global_rect().encloses(heal_caption.get_global_rect())),
				"Зілля цілком видно й підпис про лікування вміщується · %s · %d HP" % [locale, missing_hp])
	Localization.apply_locale("uk")

func verify_full_art_card(card: Control, minimum_art_height: float) -> bool:
	var art: TextureRect = card.get_node("Picture")
	var title: Label = card.get_node("Name")
	return (art.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED and art.size.y >= minimum_art_height
		and title.get_line_count() == title.get_visible_line_count()
		and title.get_global_rect().end.y < art.get_global_rect().position.y
		and art.get_global_rect().end.y < card.get_node("Footer").get_global_rect().position.y)

func verify_status_detail_fields() -> void:
	run.start(19, "hardcore")
	run.encounter("enemy_rotting_guard")
	run.face = 1
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	var battle := run.battle
	battle.create_statuses()
	battle.statuses.apply(Status.FLESH_ROT, "intent_0")
	battle.statuses.begin_exchange()
	battle.statuses.apply(Status.EXHAUSTION, "intent_0")
	battle.statuses.apply(Status.LACERATION, "lab_deep_cut")
	for locale: String in Localization.LOCALES:
		var uk := locale == "uk"
		Localization.apply_locale(locale)
		screen.refresh()
		await frames()
		var hero := "Дія: −1 енергії\nКоли: на початку наступного ходу\nТривалість: 1 хід" if uk else "Effect: −1 energy\nWhen: at the start of the next turn\nDuration: 1 turn"
		var enemy := "−3 HP ворога за тик" if uk else "−3 enemy HP per tick"
		var ticks := "Тривалість: 2 тики" if uk else "Duration: 2 ticks"
		var effect_start := "діє в поточному обміні" if uk else "active this exchange"
		var tooltip: String = hud.hero_effects.tooltip_text
		check(hero in tooltip and ticks in tooltip and effect_start in tooltip,
			"Виснаження очікує наступного ходу, активне Гниття має два тики · " + locale)
		check(enemy in hud.enemy_statuses.tooltip_text and ticks in hud.enemy_statuses.tooltip_text
			and ("з наступного обміну" if uk else "next exchange") in hud.enemy_statuses.tooltip_text,
			"Розсічення ворога має власну ціль, час першого тика й залишок · " + locale)
		hud.hero_effects.pressed.emit()
		await frames()
		check(hud.navigation.details.visible and hud.navigation.description.text == tooltip
			and get_viewport().get_visible_rect().encloses(hud.navigation.details.get_global_rect()),
			"Деталі ефектів відкриваються у штатній панелі й лишаються у вікні · " + locale)
		hud.navigation.details.hide()
		if uk:
			var renew := BattleEffectText.state_details(battle, Status.FLESH_ROT, 2, 2)
			check("зараз 2 тики · з наступного обміну 2 тики" in renew,
				"Поновлене Гниття показує залишок після оновлення без додавання тиків")
	Localization.apply_locale("uk")

func verify_stacked_status_details() -> void:
	run.encounter("enemy_bone_priest")
	run.face = 4
	run.finish_roll(run.roll_id)
	run.command("keep", [], run.revision)
	var battle := run.battle
	battle.block = 2
	battle.create_preparation()
	battle.preparation.create({"status": Status.FLESH_ROT}, battle.round_number)
	battle.create_statuses()
	for id: String in Status.ENEMY:
		battle.statuses.apply(id, "intent_0")
	battle.statuses.begin_exchange()
	var enemy_panel: Control = hud.enemy_statuses
	var tooltip: PanelContainer = enemy_panel.get_node("EffectTooltip")
	var label: Label = tooltip.get_node("Description")
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		screen.refresh()
		await frames()
		var metrics: Control = enemy_panel.get_node("Content/Row/Metrics")
		move_pointer(metrics.get_child(-2).get_global_rect().get_center())
		await frames()
		check(tooltip.is_visible_in_tree() and get_viewport().get_visible_rect().encloses(tooltip.get_global_rect())
			and label.get_visible_line_count() == label.get_line_count()
			and Status.ENEMY.all(func(id: String) -> bool: return BattleEffectText.status_name(id) in label.text),
			"Усі статуси Жреця вміщуються в бічну підказку · " + locale)
		move_pointer(Vector2(640, 620))
	Localization.apply_locale("uk")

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
	var action_hint: Control = hud.message_stone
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
	for path in ["Content/BadgeStrip/Badges/Marker", "Content/Metric/Icon/CornerMarker", "Content/Metric/Icon/Marker"]:
		var label: Label = cell.get_node(path)
		if label.visible:
			return label.text
	return ""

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
