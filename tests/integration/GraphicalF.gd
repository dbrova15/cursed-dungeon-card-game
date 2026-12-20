extends Node

const SHELL := preload("res://game/bootstrap/GameShell.tscn")
const RUN_SCENE := preload("res://game/RunScreen.tscn")
const CARD_VIEW := preload("res://game/ui/BattleCard.gd")
const P := DungeonRun.Phase
const Policy := preload("res://tests/balance/Strategies.gd")
const View := preload("res://tests/balance/DecisionView.gd")
const Search := preload("res://tests/balance/TurnSearch.gd")
const Status := DungeonBattle.Statuses

var shell: Node
var screen: RunScreen
var output: String
var checks := 0
var failures := 0
var captures := 0

func _ready() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	Engine.time_scale = 3
	Localization.apply_locale("uk")
	shell = SHELL.instantiate()
	add_child(shell)
	await capture("01-menu")
	print("Графічний F · меню готове")
	if await open_run(0):
		await fixtures()
	if "--routes" in args:
		await full_route(0, P.WON)
		await full_route(1, P.LOST)
	shell.menu.get_node("%NewGame").pressed.emit()
	var selection: CharacterSelection = shell.character_selection
	selection.transition_seconds = 0.0
	selection.start_button.pressed.emit()
	await settle()
	if shell.intro != null:
		shell.intro.fade_out_seconds = 0.0
		shell.intro.continue_button.pressed.emit()
	await settle()
	check(shell.battle != null and shell.battle.run.battle.status_state() == {"active": {}, "pending": {}}
		and shell.battle.run.battle.prepared_bonus().is_empty(), "T18 · наступний забіг стартує з чистим боєм")
	print("Графічний F · %s · %s · перевірок %d · помилок %d · кадрів %d" % [
		DisplayServer.window_get_size(), RenderingServer.get_current_rendering_method(), checks, failures, captures])
	shell.queue_free()
	await settle()
	get_tree().quit(int(failures > 0))

func open_run(seed_value: int) -> bool:
	screen = RUN_SCENE.instantiate()
	shell.add_child(screen)
	if not screen.start_new_run("normal", seed_value):
		check(false, "T01 · запуск F")
		return false
	shell.install_battle(screen)
	print("Графічний F · запуск seed ", seed_value)
	return await wait_ready()

func fixtures() -> void:
	key(KEY_ESCAPE)
	check(get_tree().paused and shell.pause_menu.visible, "Пауза з клавіатури")
	await capture("02-pause")
	key(KEY_ESCAPE)
	check(not get_tree().paused, "Відновлення з клавіатури")
	var run := screen.run
	run.encounter("enemy_rotting_guard")
	run.face = 5
	screen._on_landed(run.roll_id)
	if not await wait_ready():
		return
	await mulligan_prices(run)
	await send("keep", [])
	var b := run.battle
	b.deck.hand.assign(CARD_VIEW.V13_HERO_CARD_IDS.slice(0, 5))
	for id: String in Status.HERO + Status.ENEMY:
		b.create_statuses()
		b.statuses.apply(id, "lab_injuring_strike")
	b.statuses.begin_exchange()
	b.statuses.apply(Status.FLESH_ROT, "preparation")
	b.create_preparation()
	b.preparation.create({"damage": 4}, b.round_number)
	screen.refresh()
	check(not screen.hud.hand.get_child(0).get_node("MulliganPrice").visible, "Ціна заміни зникає після підтвердження руки")
	await capture("03-cards-and-statuses-uk")
	for index in b.deck.hand.size():
		var card := screen.hud.hand.get_child(index) as Button
		check(card.get_node("Picture").texture.resource_path.ends_with("/" + b.deck.hand[index] + ".webp")
			and not card.tooltip_text.contains("недоступний"), "T16 · місце руки " + str(index + 1))
	check(screen.hud.intent_card.get_node("Picture").texture.resource_path.ends_with("/enemy_rotting_guard.intent.e.webp"),
		"T16 · власна ілюстрація дії E Гнилого Сторожа")
	screen.hud.hero_effects.grab_focus()
	joy_inspect()
	check(screen.hud.navigation.details.visible, "Стани доступні через кнопку геймпада")
	await capture("04-active-and-pending-uk")
	screen.hud.enemy_statuses.grab_focus()
	joy_inspect()
	var enemy_detail: String = screen.hud.navigation.description.text
	check(screen.hud.navigation.details.visible and enemy_detail.contains("Травмування")
		and enemy_detail.contains("Пробита оборона") and enemy_detail.contains("підготовка"),
		"Стани ворога й підготовку видно у фокусі")
	await capture("04b-enemy-statuses-uk")
	b.deck.hand.assign(["lab_interrupting_strike", "lab_piercing_strike", "defend"])
	b.block = 6
	Localization.apply_locale("en")
	screen.hud.relocalize_battle()
	screen.refresh()
	await settle()
	for index in [0, 1]:
		var shown := screen.hud.hand.get_child(index) as Button
		check(shown.get_node("Picture").texture.resource_path.ends_with("/" + b.deck.hand[index] + ".webp")
			and not shown.tooltip_text.contains("unavailable"), "T16 · решта нових карт героя")
	var card := screen.hud.hand.get_child(0) as Button
	click(card)
	check(b.prepared == ["lab_interrupting_strike"], "Підготовка карти кліком миші")
	var next := screen.hud.card_summary as Button
	check(next.tooltip_text.contains("disrupted") and not next.tooltip_text.contains("unavailable"),
		"T17 · прогноз показав зрив англійською")
	next.grab_focus()
	joy_inspect()
	check(screen.hud.navigation.details.visible, "Прогноз читається за фокусом")
	await capture("05-interruption-forecast-en")
	joy_inspect()
	await send("undo", 0)
	check(b.prepared.is_empty() and not next.tooltip_text.contains("disrupted"), "T17 · скасування прогнозу")
	await send("card", 0)
	var forecast := BattlePreview.calculate(b)
	await send("end")
	check(run.hero.hp == int(forecast.hero_hp) and b.hp == int(forecast.enemy_hp), "T17 · виконання через RunScreen")
	await boss_fixture()
	await short_rewards()
	shell.return_to_menu()

func mulligan_prices(run: DungeonRun) -> void:
	var hud := screen.hud
	var initial_hand := run.battle.deck.hand.duplicate()
	var initial_hp := run.hero.hp
	run.battle.deck.hand.assign(["strike", "defend", "corruption", "lunge", "step_back"])
	screen.refresh()
	await settle()
	var price_label: Label = hud.hand.get_child(2).get_node("MulliganPrice/Caption")
	var extra_label: Label = hud.hand.get_child(3).get_node("MulliganPrice/Caption")
	var caption: Label = hud.mulligan_caption
	var confirm: Button = hud.mulligan_confirm
	var replace_icon: Texture2D = hud.mulligan_replace_icon
	check(price_label.is_visible_in_tree() and price_label.text == "Заміна · −2 HP"
		and extra_label.text == "Безкоштовно" and caption.text == "Залишити руку"
		and confirm.icon != null and confirm.icon == hud.battle_actions.end_turn_button.icon,
		"Ціна Скверни й дія для порожнього вибору видимі до заміни")
	var button_bounds := confirm.get_global_rect()
	var caption_bounds := caption.get_global_rect()
	var orb_bounds: Rect2 = hud.hero_vitals.get_node("Orb").get_global_rect()
	var intent_bounds: Rect2 = hud.intent_card.get_global_rect()
	var axis_x := orb_bounds.get_center().x
	check(confirm.text.is_empty() and button_bounds.size.is_equal_approx(hud.battle_actions.end_turn_button.custom_minimum_size)
		and caption_bounds.end.x < button_bounds.position.x and caption_bounds.position.y >= orb_bounds.end.y
		and button_bounds.position.y >= orb_bounds.end.y and screen.get_viewport_rect().encloses(button_bounds),
		"Під кулею HP кнопка розміру «Кінець ходу» й окремий підпис")
	check(is_equal_approx(button_bounds.get_center().x, axis_x)
		and is_equal_approx(intent_bounds.get_center().x, axis_x),
		"Карта наміру, куля HP і кнопка стартової руки мають спільну вісь")
	await capture("02a-mulligan-initial-uk")
	click(hud.hand.get_child(0))
	click(hud.hand.get_child(1))
	check(caption.text == "Замінити 2\n0 HP" and extra_label.text == "Заміна · −2 HP"
		and replace_icon != null and confirm.icon == replace_icon,
		"Безкоштовна заміна має іконку, наступна звичайна карта має ціну")
	click(hud.hand.get_child(2))
	click(hud.hand.get_child(3))
	check(caption.text == "Замінити 4\n−4 HP" and confirm.accessibility_name == "Замінити 4 −4 HP"
		and hud.info.text.contains("%d → %d HP" % [initial_hp, initial_hp - 4])
		and run.hero.hp == initial_hp and confirm.icon == replace_icon,
		"Платна заміна має іконку, сумарну ціну й прогноз HP")
	await capture("02b-mulligan-price-uk")
	click(hud.hand.get_child(0))
	check(extra_label.text == "Безкоштовно" and caption.text == "Замінити 3\n−2 HP",
		"Зняття вибору звільняє безкоштовну заміну")
	run.hero.hp = 2
	hud.update_mulligan(run)
	check(hud.mulligan_confirm.disabled and hud.info.text.contains("щонайменше 1 HP"), "Заміну за останні HP заблоковано")
	run.hero.hp = initial_hp
	hud.update_mulligan(run)
	Localization.apply_locale("en")
	hud.relocalize_battle()
	check(price_label.text == "Swap · −2 HP" and extra_label.text == "Free swap"
		and caption.text == "Replace 3\n−2 HP" and confirm.accessibility_name == "Replace 3 −2 HP"
		and confirm.icon == replace_icon
		and hud.info.text.contains("HP after swaps"), "Ціна карти, кількість і прогноз локалізуються")
	await capture("02c-mulligan-price-en")
	for index in [1, 2, 3]:
		click(hud.hand.get_child(index))
	check(caption.text == "Keep Hand" and confirm.icon == hud.battle_actions.end_turn_button.icon,
		"Пісочний годинник повертається після зняття вибору з усіх карт")
	Localization.apply_locale("uk")
	run.battle.deck.hand.assign(initial_hand)
	screen.refresh()

func boss_fixture() -> void:
	var run := screen.run
	run.encounter("enemy_bone_priest")
	run.face = 5
	screen._on_landed(run.roll_id)
	if not await wait_ready():
		return
	await send("keep", [])
	var priest := run.battle
	priest.hp = 3
	priest.create_statuses()
	priest.statuses.apply(Status.LACERATION, "lab_deep_cut")
	priest.statuses.begin_exchange()
	screen.refresh()
	await send("end")
	check(not priest.seal and priest.hp == 11, "T09 · Жрець переходить у фазу II з 11 HP від тика")
	screen.hud.journal.toggle_history()
	await capture("06-boss-transition-en")
	screen.hud.journal.toggle_history()

func short_rewards() -> void:
	var run := screen.run
	run.phase = P.REWARD
	run.reward_ids.assign(["lab_interrupting_strike", "lab_piercing_strike"])
	screen.refresh()
	await settle()
	var popup = screen.hud.decision_popup
	var offers := popup.rewards as HBoxContainer
	for column in offers.get_children():
		var card := column.get_child(0) as Button
		check(card.scene_file_path.ends_with("RewardCardBack.tscn") and card.tooltip_text.is_empty(),
			"T15 · коротка нагорода сліпа")
	await capture("07-blind-reward-en")
	var before := run.cards.duplicate()
	var chosen := offers.get_child(0).get_child(0) as Button
	click(chosen)
	if not await until(func(): return popup.reward_ok.is_visible_in_tree(), "анімоване відкриття нагороди"):
		return
	check(offers.get_child(0).get_child(0).scene_file_path.ends_with("CardView.tscn")
		and offers.get_child(1).get_child(0).scene_file_path.ends_with("RewardCardBack.tscn")
		and run.cards == before, "T15 · лише обрана позиція показала карту")
	await capture("08-revealed-reward-en")
	click(popup.reward_ok)
	check(run.cards.count("lab_interrupting_strike") == before.count("lab_interrupting_strike") + 1,
		"T15 · підтвердження застосувало одну нагороду")
	run.phase = P.REWARD
	run.reward_ids.assign(["lab_piercing_strike"])
	screen.refresh()
	await settle()
	check(offers.get_child_count() == 1 and offers.get_child(0).get_child(0).scene_file_path.ends_with("RewardCardBack.tscn"),
		"T15 · єдина нагорода теж сліпа")

func full_route(seed_value: int, expected: P) -> void:
	if not await open_run(seed_value):
		return
	var policy := Policy.new("tactical", seed_value, true)
	for step in 100:
		var run := screen.run
		match run.phase:
			P.WON, P.LOST:
				check(run.phase == expected and run.room == 7, "T18 · Normal seed %d · %s" % [seed_value, P.find_key(run.phase)])
				await capture("route-%d-%s" % [seed_value, P.find_key(run.phase).to_lower()])
				shell.return_to_menu()
				return
			P.MULLIGAN:
				await send("keep", policy.mulligan(View.mulligan_state(run, true), View.mulligan_options(run.battle)))
			P.PLAY:
				var battle_view := View.battle_state(run, true)
				var turn := Search.choose(run.battle, battle_view, policy, 128, 24)
				if policy.flee(battle_view, turn.forecast):
					await send("escape")
					await send("flee")
				else:
					var prepared := []
					for index: int in turn.order:
						await send("card", Search.adjusted_index(index, prepared))
						prepared.append(index)
					await send("end")
			P.EVENT:
				await send("event", policy.option(View.run_state(run), View.event_options(run)).id)
			P.REWARD:
				var slot := int(policy.option(View.run_state(run), View.reward_options(run, true)).slot)
				var popup = screen.hud.decision_popup
				popup.rewards.get_child(slot).get_child(0).pressed.emit()
				if not await until(func(): return popup.reward_ok.is_visible_in_tree(), "вибрана нагорода"):
					break
				popup.reward_ok.pressed.emit()
				await wait_ready()
			P.TARGET:
				await send("target", policy.target(View.run_state(run), View.target_options(run)))
			_:
				break
	check(false, "T18 · маршрут завершився до кінцевої фази")

func send(action: String, value: Variant = null) -> void:
	var version := screen.run.revision
	screen._on_action(action, value, version)
	await wait_ready()
	if screen.run.revision == version:
		check(false, "Команду не виконано · " + action)

func wait_ready() -> bool:
	return await until(func(): return not screen.resolving and screen.run.phase != P.ROLL_INTENT, "кінцевий стан анімації · " + str(P.find_key(screen.run.phase)))

func until(condition: Callable, label: String) -> bool:
	var deadline := Time.get_ticks_msec() + 35000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if not condition.call():
		check(false, "Вичерпано очікування · " + label)
		return false
	return true

func settle() -> void:
	for frame in 3:
		await get_tree().process_frame

func capture(name: String) -> void:
	await settle()
	RenderingServer.force_draw(true)
	var image := get_viewport().get_texture().get_image()
	var result := image.save_png(output.path_join(name + ".png"))
	check(result == OK and not image.is_empty(), "Збережено кадр · " + name)
	captures += int(result == OK)

func click(button: Button) -> void:
	var points := button.get_global_rect()
	var local_center := points.get_center()
	var position := get_viewport().get_stretch_transform() * local_center
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		get_viewport().push_input(event)

func key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		get_viewport().push_input(event)

func joy_inspect() -> void:
	for pressed in [true, false]:
		var entry := InputEventJoypadButton.new()
		entry.button_index = JOY_BUTTON_X
		entry.pressed = pressed
		get_viewport().push_input(entry)

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
