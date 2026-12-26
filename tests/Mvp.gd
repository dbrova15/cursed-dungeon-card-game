extends Node

const P := DungeonRun.Phase
const PLAYER_BACK := preload("res://game/assets/art/catacombs/card_backs/ui/card_back_player.png")
const DUNGEON_BACK := preload("res://game/assets/art/catacombs/card_backs/ui/card_back_dungeon.png")
var errors: Array[String] = []
var checks := 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		errors.append(label)
		push_error(label)

func _ready() -> void:
	Localization.apply_locale("uk")
	if not preload("res://tests/fixtures/HistoricalV11.gd").install():
		get_tree().quit(1)
		return
	check(GameRoot.ready_to_play, "Завантаження контенту: " + Registry.error)
	if not GameRoot.ready_to_play:
		get_tree().quit(1)
		return
	preload("res://tests/RunRules.gd").new(check).verify()
	preload("res://tests/BattleRules.gd").new(check).verify()
	check_ui.call_deferred()

func check_ui() -> void:
	var main := preload("res://game/RunScreen.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("Interface/HUD")
	await get_tree().process_frame
	check(hud.get_node("DungeonBackIcon").visible and not hud.get_node("DiscardIcon").visible,
		"На старті видно сорочку підземелля, порожній скид приховує карти")
	check_dungeon_stack_phases(hud, main.run)
	check_discard_stack_sizes(hud)
	var timings: Array[float] = [hud.arena.arrival_seconds, hud.arena.approach_seconds, hud.arena.discard_seconds,
		hud.deck_motion.deal_seconds, hud.deck_motion.return_seconds, hud.deck_motion.discard_seconds]
	check(timings.all(func(seconds: float): return is_equal_approx(seconds, 1.0)), "Усі рухи карт налаштовано на одну секунду")
	check(main.start_new_run("easy", 11) and main.run.phase == P.ROLL_INTENT and main.run.difficulty == "easy",
		"Старт забігу з переданою складністю")
	var intro: Control = main.enemy_intro
	var board := main.get_node("Board")
	check(intro.visible and board.active_token < 0 and hud.hand.get_child_count() == 0,
		"Попап ворога відкривається до першого кидка й роздачі")
	var revision: int = main.run.revision
	main._on_landed(main.run.roll_id)
	check(main.run.revision == revision and main.run.battle.round_number == 0,
		"Сигнал кубика під попапом не починає перший хід")
	await click(intro.continue_button)
	check(not intro.visible and main.displayed_roll == main.run.roll_id and not intro.sound.playing,
		"До бою закриває попап, зупиняє звук і запускає перший кидок")
	var first_roll: int = board.active_token
	var launched_velocity: Vector3 = board.die.linear_velocity
	intro.continue_button.pressed.emit()
	check(first_roll == main.run.roll_id and board.active_token == first_roll
		and board.die.linear_velocity == launched_velocity, "Повторне підтвердження не запускає другий кидок")
	var roll_deadline := get_tree().create_timer(main.get_node("Board").max_roll_seconds + 0.20)
	while main.run.phase == P.ROLL_INTENT and roll_deadline.time_left > 0.0:
		await get_tree().physics_frame
	check(hud.hand.get_child_count()==5 and main.run.phase == P.MULLIGAN,"Сигнал кубика та п’ять карт")
	# Роздача готує графіку після кадрів компонування, незалежно від тривалості кидка.
	for frame in 4:
		if hud.deck_motion.get_child_count() > 0:
			break
		await get_tree().process_frame
	await check_deal_and_mulligan(main, hud)
	var intent: Button = hud.get_node("Intent")
	var intent_title: String = main.run.battle.intent.name
	check(intent.visible and intent.get_node("Name").text == intent_title, "Оголошена карта ворога")
	check(RunText.intent(main.run.battle.intent) in intent.tooltip_text, "Ефект наміру в підказці")
	check(main.run.phase == P.PLAY,"Клік підтвердження руки")
	check(hud.get_node("DungeonBackIcon").visible
		and hud.get_node("DungeonBackIcon").texture == DUNGEON_BACK
		and hud.get_node("DrawIcon").texture == PLAYER_BACK,
		"Під час бою підземелля має зелену сорочку, а колода гравця золоту")
	main.run.battle.deck.hand.assign(["defend","vow","strike","strike","defend"])
	main.run.battle.block = 2
	main.refresh()
	await get_tree().process_frame
	var original_hp: int = main.run.battle.hp
	var card: Button = hud.hand.get_child(2)
	var model := Registry.get_card(main.run.battle.deck.hand[2])
	var untouched_positions: Array[Vector2] = []
	for i in [0, 1, 3, 4]:
		untouched_positions.append(hud.hand.get_child(i).global_position)
	var art: TextureRect = card.get_node("Picture")
	check(is_equal_approx(art.size.y / card.size.y, 83.0 / 169.0), "Ілюстрація займає половину карти")
	var metric: Label = card.get_node("Footer/Effects").get_child(0).get_node("Content/Metric/Value")
	check(metric.text == str(int(model.effects.damage)) and String(model.tooltip) in card.tooltip_text,
		"На карті видно шкоду, повні правила доступні в підказці")
	var play_sound: AudioStreamPlayer = hud.arena.card_play
	var check_pickup_sound := func() -> void:
		check(get_viewport().gui_is_dragging() and play_sound.playing, "Карта озвучується при підхопленні")
		play_sound.stop()
	await drag(card, Vector2(205, 454), check_pickup_sound)
	check(main.run.battle.prepared.is_empty(), "Відпускання поза ареною")
	check(not play_sound.playing, "Відпускання поза ареною не повторює звук")
	await drag(card, hud.arena.get_global_rect().get_center(), check_pickup_sound)
	check(not play_sound.playing, "Відпускання на арені не повторює звук підхоплення")
	check(main.run.hero.energy==2 and hud.hand.get_child_count()==4 and hud.arena.staged.size()==1,"Перетягування на арену")
	var positions_after_play: Array[Vector2] = []
	for remaining: Control in hud.hand.get_children():
		positions_after_play.append(remaining.global_position)
	check(positions_after_play == untouched_positions, "Розіграш середньої карти залишає інші на своїх місцях")
	var row: Marker2D = hud.arena.get_node("PreparedRow")
	var dragged: Button = hud.arena.staged[0]
	var glint: Control = dragged.get_node("LandingGlint")
	var contact_edges: Array[float] = []
	glint.visibility_changed.connect(func():
		if glint.visible:
			contact_edges.append(dragged.position.y + dragged.size.y * dragged.scale.y)
	)
	check(hud.arena.arrivals.has(dragged), "Перетягнута карта продовжує рух після відпускання")
	await get_tree().create_timer(hud.arena.arrival_seconds + 0.08).timeout
	var card_height := dragged.size.y * dragged.scale.y
	check(contact_edges.size() == 1 and is_equal_approx(contact_edges[0], row.position.y + 169.0 * hud.arena.TABLE_SCALE.y)
		and not glint.visible, "Спалах з’являється під нижнім краєм у момент дотику до плити")
	check(dragged.position.y + card_height <= hud.arena.size.y
		and dragged.position.y + card_height / 2.0 > hud.arena.size.y / 2.0, "Ряд карт ближче до гравця і в межах арени")
	check(main.run.battle.hp == original_hp, "Шкода відкладена до зіткнення")
	check(hud.hero_vitals.health_label.text == "HP\n32/32", "Живий індикатор HP")
	check("Скверна · 0" in hud.hero_statuses.tooltip_text, "Лічильник Скверни в колоді")
	check("Доступна енергія · 2" in hud.hero_statuses.tooltip_text, "Енергія після підготовки карти")
	check(hud.get_node("Slot3").visible and hud.hand.get_child_count() == 4,"Порожнє заглиблення після розіграшу")
	var clicked: Button = hud.hand.get_child(0)
	var origin := clicked.global_position
	clicked.pressed.connect(func():
		var launched: Button = hud.arena.staged[1]
		check(launched.global_position.is_equal_approx(origin) and hud.arena.arrivals.has(launched), "Клік запускає карту з руки")
		check(play_sound.playing, "Звичайний клік озвучує політ карти")
	, CONNECT_ONE_SHOT)
	await click(clicked)
	var landing: Button = hud.arena.staged[1]
	var original_flight: Tween = hud.arena.arrivals[landing]
	await get_tree().create_timer(hud.arena.arrival_seconds * 0.22).timeout
	check(landing.global_position.y < origin.y - 30.0 and hud.arena.arrivals.has(landing), "Карта проходить проміжну позицію")
	await click(hud.hand.get_child(0))
	check(hud.arena.arrivals.get(landing) == original_flight and hud.arena.arrivals.size() == 2,
		"Наступний клік уточнює позицію без перезапуску попереднього польоту")
	await original_flight.finished
	check(not hud.arena.arrivals.has(landing) and is_equal_approx(landing.position.y, dragged.position.y)
		and landing.position.x > hud.arena.staged[0].position.x, "Карта приземляється в підготовлений ряд")
	await check_return(main, hud, landing, origin)
	await click(hud.hand.get_child(-1))
	check(hud.arena.arrivals.size() == 1, "Остання карта ще летить перед завершенням ходу")
	await check_exchange(main, hud, intent, intent_title)
	main = await check_journal(main, hud)
	hud = main.hud
	await check_clash_layout(hud.arena)
	await preload("res://tests/RulesUi.gd").new(check, click, get_tree()).verify(main, hud)
	main.stop_audio()
	main.queue_free()
	# Аудіопотік звільняє активне відтворення після завершення обробки мікшером.
	await get_tree().create_timer(0.12).timeout
	print("Перевірок %d · помилок %d" % [checks,errors.size()])
	get_tree().quit(int(not errors.is_empty()))

func check_dungeon_stack_phases(hud: Control, current_run: DungeonRun) -> void:
	var sample := DungeonRun.new()
	sample.start(11)
	for entry: Array in [
		[P.ROLL_INTENT, 0, 3], [P.MULLIGAN, 0, 3], [P.PLAY, 0, 3], [P.ESCAPE, 0, 3],
		[P.REWARD, 0, 3], [P.EVENT, 1, 3], [P.TARGET, 3, 3], [P.WON, 7, 0], [P.LOST, 7, 1],
	]:
		sample.phase = entry[0]
		sample.room = entry[1]
		hud.show_dungeon_stack(sample)
		var matches := true
		for i in hud.dungeon_backs.size():
			var card: Texture2D = hud.dungeon_backs[i].texture
			matches = matches and hud.dungeon_backs[i].visible == (i < entry[2]) and card == DUNGEON_BACK
		check(matches, "Висота стосу підземелля · " + String(P.find_key(sample.phase)))
		var caption: Label = hud.get_node("Dungeon")
		var room_text := "Кімната %d/8" % (sample.room + 1)
		check(caption.text == room_text and caption.tooltip_text.get_slice("\n", 1) == room_text
			and caption.tooltip_text.get_slice_count("\n") == 2,
			"Підказка відкриває лише поточну кімнату · " + String(P.find_key(sample.phase)))
	hud.show_dungeon_stack(current_run)

func check_discard_stack_sizes(hud: Control) -> void:
	var ids: Array[String] = ["strike", "defend", "vow"]
	for count in [1, 3, 0]:
		hud.show_discard_stack(ids.slice(0, count))
		var layers_match := true
		for index in hud.discard_cards.size():
			var layer: TextureRect = hud.discard_cards[index]
			layers_match = layers_match and layer.visible == (index < count) and layer.texture == PLAYER_BACK
		var label: Label = hud.get_node("Discard")
		check(layers_match and label.text == "Скид"
			and label.tooltip_text.is_empty() == (count == 0),
			"Золоті шари й підказка скиду без лічильника · %d карт" % count)

func check_return(main: Node, hud: Control, card: Button, original_slot: Vector2) -> void:
	var from := card.get_global_rect()
	var name: String = card.get_node("Name").text
	var other: Button = hud.arena.staged.back()
	var other_flight: Tween = hud.arena.arrivals.get(other)
	await click(card)
	check(main.run.battle.prepared.size() == 2 and main.run.hero.energy == 1 and hud.arena.staged.back() == other
		and other_flight != null and hud.arena.arrivals.get(other) == other_flight,
		"Повернення середньої карти зберігає решту ряду, поточний політ і відновлює енергію")
	var target: Button = hud.hand.get_child(-1)
	check(target.global_position == original_slot, "Карта повертається у свій початковий слот")
	var proxy: Control = hud.deck_motion.get_child(0)
	var first = hud.deck_motion.active_returns[0]
	check(not main.resolving and target.modulate.a == 0.0 and proxy.get_node("Name").text == name
		and proxy.get_global_rect().position.distance_to(from.position) < 2.0, "Повернення починається на арені з одним видимим екземпляром")
	var undo_version: int = main.run.revision
	main._on_action("card", target.get_index(), undo_version)
	check(main.run.revision == undo_version, "Карта у польоті ще не приймає команду викладання")
	await click(hud.hand.get_child(0))
	check(main.run.revision == undo_version + 1 and hud.deck_motion.active_returns[0] == first
		and first.index == 1 and hud.hand.get_child(1).modulate.a == 0.0 and main.run.hero.energy == 0
		and hud.hand.get_child(1).global_position == original_slot,
		"Можна викласти іншу карту, а ціль повернення лишається на місці")
	await click(hud.arena.staged[0])
	check(main.run.revision == undo_version + 2 and hud.deck_motion.active_returns.size() == 2
		and hud.deck_motion.active_returns[0] == first and hud.hand.get_child(2).modulate.a == 0.0
		and main.run.hero.energy == 1, "Можна забрати іншу карту, поки перша ще в польоті")
	var rebased_target: Button = hud.hand.get_child(1)
	await get_tree().create_timer(hud.deck_motion.return_seconds * 0.5).timeout
	var midway := proxy.get_global_rect().position
	check(rebased_target.modulate.a == 0.0 and first.destination.is_equal_approx(rebased_target.global_position)
		and midway.y > from.position.y + 30.0 and midway.y < rebased_target.global_position.y - 30.0,
		"Карта продовжує політ до актуального місця в руці")
	await hud.deck_motion.returns_finished
	await get_tree().process_frame
	check(not main.resolving and hud.deck_motion.get_child_count() == 0 and rebased_target.modulate.a == 1.0
		and rebased_target.get_node("Name").text == name and rebased_target.mouse_filter == Control.MOUSE_FILTER_STOP
		and hud.hand.get_child(2).modulate.a == 1.0 and main.run.battle.deck.hand.count("defend") == 2,
		"Обидві карти займають свої місця в руці без зайвих копій")

func check_exchange(main: Node, hud: Control, intent: Button, intent_title: String) -> void:
	var turn_version: int = main.run.revision
	var intent_position := intent.global_position
	main.run.battle.deck.draw_pile.clear()
	var message_bounds: Rect2 = hud.message_stone.get_global_rect()
	await click(hud.battle_actions.end_turn_button)
	check(main.resolving and main.run.revision == turn_version, "Початок зіткнення")
	check(hud.message_stone.is_visible_in_tree() and hud.info.text == Localization.text("hud.exchange")
		and hud.message_stone.get_global_rect().is_equal_approx(message_bounds),
		"Зіткнення карт показано в рамці підказки ходу")
	check(hud.arena.arrivals.size() == 1, "Остання карта завершує приземлення перед зіткненням")
	var flying: Button = hud.arena.get_child(-1)
	check(not intent.visible and flying.get_node("Name").text == intent_title, "На арену летить оголошена карта")
	check(flying.global_position.distance_to(intent_position) < 8.0, "Карта летить з-під портрета ворога")
	main._on_action("end", null, turn_version)
	var cards: Array[Button] = hud.arena.staged.duplicate()
	cards.append(flying)
	var separated := true
	var deadline := get_tree().create_timer(hud.arena.arrival_seconds + hud.arena.approach_seconds + 0.2)
	while main.run.revision == turn_version and deadline.time_left > 0.0:
		await get_tree().process_frame
		if hud.arena.arrivals.is_empty():
			separated = separated and cards_in_order(cards)
	check(main.run.revision == turn_version + 1 and separated and cards_in_order(cards),
		"Карти не перекриваються під час зближення й зіткнення")
	check(hud.deck_motion.get_child_count() == 2 and hud.hand.get_child(0).modulate.a == 0.0, "Невикористані карти летять із руки у скид")
	await hud.arena.settled
	await get_tree().process_frame
	check(not main.resolving and main.run.revision == turn_version+1 and main.run.battle.prepared.is_empty(), "Рівно один розрахунок після анімації")

func check_clash_layout(arena: Control) -> void:
	arena.show()
	var full_row: Array[String] = ["strike", "defend", "vow", "guarded_step", "dark_resolve", "dark_resolve", "step_back"]
	var empty_row: Array[String] = []
	for ids: Array[String] in [full_row, empty_row]:
		arena.render(ids, 1, true)
		if not ids.is_empty():
			var full_scale := cards_in_order(arena.staged)
			var viewport := get_viewport().get_visible_rect()
			for prepared: Button in arena.staged:
				full_scale = full_scale and viewport.encloses(prepared.get_global_rect()) \
					and is_equal_approx(prepared.scale.x, arena.prepared_card_scale)
				var order: Panel = prepared.get_node("PreparedOrder")
				var marker := order.get_rect()
				check(order.visible and is_equal_approx(marker.get_center().x, prepared.size.x * 0.5)
					and marker.get_center().y < 0 and marker.end.y >= 0
					and not marker.intersects(prepared.get_node("Name").get_rect())
					and not marker.intersects(prepared.get_node("Picture").get_rect()),
					"Номер %s по центру над рамкою, поза назвою та ілюстрацією" % order.get_node("Value").text)
			check(full_scale, "Сім підготовлених карт зберігають розмір і не перекриваються")
		arena.resolve("enemy_rotting_guard_strike_slime", "Удар Сторожа", "", Vector2(694, 58), {"damage": 7})
		var cards: Array[Button] = arena.staged.duplicate()
		cards.append(arena.get_child(-1))
		await arena.contact
		var bounds: Rect2 = arena.get_global_rect()
		var fits := cards_in_order(cards)
		for card in cards:
			fits = fits and bounds.encloses(card.get_global_rect())
		check(fits, "Усі карти в межах арени при зіткненні · карт героя %d" % ids.size())
		await get_tree().create_timer(0.16).timeout
		check(cards_in_order(cards) and cards[-1].modulate.a == 1.0,
			"Після відскоку карти залишаються видимі й відокремлені · карт героя %d" % ids.size())
		await arena.settled

func cards_in_order(cards: Array[Button]) -> bool:
	for i in range(1, cards.size()):
		if cards[i - 1].get_global_rect().end.x > cards[i].get_global_rect().position.x:
			return false
	return true

func check_deal_and_mulligan(main: Node, hud: Control) -> void:
	var motion = hud.get_node("DeckMotion")
	check(main.resolving and motion.get_child_count() == 5 and hud.hand.get_child(0).modulate.a == 0.0, "Стартова рука летить сорочкою догори")
	var draw_top: TextureRect = hud.get_node("DrawIcon")
	var flying_back: TextureRect = motion.get_child(0)
	check(draw_top.visible and hud.get_node("DrawMiddle").visible and hud.get_node("DrawBottom").visible
		and draw_top.texture == PLAYER_BACK and hud.get_node("DrawMiddle").texture == PLAYER_BACK
		and hud.get_node("DrawBottom").texture == PLAYER_BACK and flying_back.texture == PLAYER_BACK
		and flying_back.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		and is_equal_approx(flying_back.scale.x, flying_back.scale.y),
		"Стос добору й роздача показують золоту сорочку зі збереженням пропорцій")
	await get_tree().create_timer(motion.deal_seconds + 4 * motion.interval + 0.08).timeout
	check(not main.resolving and motion.get_child_count() == 0 and hud.hand.get_child(4).modulate.a == 1.0, "Роздача відкриває усі карти")
	var selected: Button = hud.hand.get_child(0)
	await click(selected)
	await click(hud.hand.get_child(3))
	var before: int = main.run.battle.deck.draw_pile.size()
	await click(hud.mulligan_confirm)
	check(main.resolving and motion.get_child_count() == 2 and selected.modulate.a == 0.0, "Обрані карти летять у скид")
	await get_tree().create_timer(motion.discard_seconds + motion.interval * 0.55 + 0.12).timeout
	check(main.resolving and motion.get_child_count() == 2 and hud.hand.get_child(4).modulate.a == 0.0, "Колода роздає дві карти заміни")
	await get_tree().create_timer(motion.deal_seconds + motion.interval + 0.08).timeout
	check(not main.resolving and hud.hand.get_child_count() == 5 and hud.hand.get_child(4).modulate.a == 1.0
		and main.run.battle.deck.draw_pile.size() == before - 2, "Стартова заміна відкриває добрані карти")
	var discard: Array[String] = main.run.battle.deck.discard_pile
	var discard_top: TextureRect = hud.get_node("DiscardIcon")
	var names := PackedStringArray()
	for i in range(discard.size() - 1, -1, -1):
		names.append(Registry.get_card(discard[i]).name)
	check(discard.size() == 2 and discard_top.visible and hud.get_node("DiscardMiddle").visible
		and not hud.get_node("DiscardBottom").visible and discard_top.texture == PLAYER_BACK
		and hud.get_node("Discard").tooltip_text == "\n".join(names),
		"Дві карти скиду показано золотими сорочками з іменами в підказці")
	var flight := create_tween().set_parallel()
	motion.recycle(flight, draw_top.get_global_rect(), 0.0)
	var recycled_back: TextureRect = motion.get_child(0)
	check(recycled_back.texture == PLAYER_BACK and recycled_back.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		and recycled_back.get_global_rect().get_center().is_equal_approx(discard_top.get_global_rect().get_center()),
		"Перетасування починається над скидом із золотою сорочкою")
	await flight.finished

func check_journal(main: Node, hud: Control) -> Node:
	var journal = hud.get_node("BattleJournal")
	var frame_bounds: Rect2 = hud.message_stone.get_global_rect()
	check(hud.info.is_visible_in_tree() and "Хід 1" in hud.info.text
		and frame_bounds.encloses(hud.info.get_global_rect())
		and frame_bounds.is_equal_approx(Rect2(310.0, 123.32, 660.0, 69.6)),
		"Підсумок ходу видно в спільній рамці на погодженій висоті")
	var hero_block: Label = journal.get_node("Floats/HeroBlock")
	var enemy_block: Label = journal.get_node("Floats/EnemyBlock")
	check(hero_block.text == "3 заблоковано" and enemy_block.text == "2 заблоковано", "Спливають цифри блоку обох сторін")
	var hud_bounds := hud.get_global_rect()
	var midpoint := hud_bounds.get_center()
	var hero_numbers := hero_block.get_global_rect().merge(journal.get_node("Floats/Hero").get_global_rect())
	var enemy_numbers := enemy_block.get_global_rect().merge(journal.get_node("Floats/Enemy").get_global_rect())
	check(hud_bounds.encloses(hero_numbers) and hud_bounds.encloses(enemy_numbers)
		and hero_numbers.end.x <= midpoint.x and enemy_numbers.position.x >= midpoint.x
		and hero_numbers.end.y <= midpoint.y and enemy_numbers.end.y <= midpoint.y
		and not hero_numbers.intersects(frame_bounds) and not enemy_numbers.intersects(frame_bounds),
		"Спливні числа з боків арени не перекривають підсумок обміну")
	check("Ворог заблокував 2" in hud.info.text
		and hud.info.get_visible_line_count() == hud.info.get_line_count(), "Підсумок вміщує блок обох сторін")
	await click(journal.button)
	var row: Control = journal.panel.rows.get_child(0)
	var toggle: Button = row.get_node("Toggle")
	var detail: Label = row.get_node("Detail/Body")
	check(journal.panel.visible and "Хід 1" in toggle.text and "заблокував" not in toggle.text
		and not detail.is_visible_in_tree(), "Журнал відкривається зі згорнутим коротким підсумком")
	await click(toggle)
	check(detail.is_visible_in_tree() and "Ворог заблокував 2" in detail.text
		and "шкоди" in detail.text, "Клік відкриває фактичну шкоду й блок")
	await click(toggle)
	check(not detail.is_visible_in_tree(), "Повторний клік згортає подробиці")
	await click(journal.get_node("HistoryPanel/Column/Header/Close"))
	check(not journal.panel.visible, "Журнал закривається")
	await get_tree().create_timer(journal.summary_timer.time_left + 0.1).timeout
	var hint_key := "hud.rolling" if main.run.phase == P.ROLL_INTENT else "hud.turn"
	check(journal.active_summary == null and hud.info.is_visible_in_tree() and hud.info.text == Localization.text(hint_key)
		and hud.message_stone.get_global_rect().is_equal_approx(frame_bounds),
		"Підсумок зникає, а підказка відповідає поточній фазі")
	var roll_deadline := get_tree().create_timer(main.get_node("Board").max_roll_seconds + 0.20)
	while main.run.phase == P.ROLL_INTENT and roll_deadline.time_left > 0.0:
		await get_tree().physics_frame
	var next_turn_hint := Localization.text("hud.turn")
	check(journal.active_summary == null and hud.info.is_visible_in_tree() and hud.info.text == next_turn_hint
		and hud.message_stone.get_global_rect().is_equal_approx(frame_bounds) and hud.turn_number.text == "Хід 2",
		"Підказка наступного ходу повертається після підсумку")
	await wait_for_hand(main)
	check(main.run.battle.round_number == 2 and hud.hand.get_child_count() == 5
		and hud.hand.get_child(4).modulate.a == 1.0, "Наступна роздача поповнює руку зі скиду")
	main.run.hero.hp = 1
	main.run.hero.block = 0
	await click(hud.battle_actions.end_turn_button)
	await hud.arena.settled
	await get_tree().process_frame
	await click(journal.button)
	check(main.run.phase == P.LOST and "Поразка · 2 ходи · HP героя 0" in journal.panel.ending.text, "Журнал зберігає підсумок поразки")
	check(hud.hero_vitals.health_label.text == "HP\n0/32"
		and is_zero_approx(hud.hero_vitals.vitality_material.get_shader_parameter("fill_ratio")),
		"Під час поразки куля показує нуль HP")
	check(hud.demo_ending.visible and hud.ending_result.text == Localization.text("phase.lost")
		and hud.ending_story.text == Localization.text("ending.loss_progress", {
			"room": main.run.room + 1, "total": main.run.route.size(),
		})
		and not hud.ending_heading.visible and hud.demo_ending.get_global_rect().encloses(hud.ending_menu.get_global_rect()),
		"Поразка показує досягнуту кімнату й повернення до меню в одному вікні")
	var menu_requests: Array[bool] = []
	main.main_menu_requested.connect(func(): menu_requests.append(true))
	await click(journal.panel.close)
	await click(hud.ending_menu)
	remove_child(main)
	main.queue_free()
	main = preload("res://game/RunScreen.tscn").instantiate()
	add_child(main)
	hud = main.hud
	journal = hud.journal
	enemy_block = journal.get_node("Floats/EnemyBlock")
	check(menu_requests.size() == 1 and main.start_new_run("easy", 11)
		and not journal.panel.visible and journal.battle.turn_history.is_empty(),
		"Повернення до меню і новий забіг відкривають порожній журнал")
	await click(main.enemy_intro.continue_button)
	var absorbed := DungeonBattle.TurnResult.new()
	absorbed.enemy_block_used = 6
	journal.show_floats(absorbed)
	check(enemy_block.text == "6 заблоковано" and journal.get_node("Floats/Enemy").text.is_empty(), "Повний блок ворога видно без втрати HP")
	await wait_for_hand(main)
	main.run.room = 7
	main.run.encounter("enemy_bone_priest")
	main.run.face = 1
	main.run.finish_roll(main.run.roll_id)
	main.run.command("keep", [], main.run.revision)
	main.run.battle.seal = false
	main.run.battle.hp = 1
	main.run.battle.deck.hand.assign(["strike", "defend"])
	main.refresh()
	check(hud.get_node("DungeonBackIcon").visible and not hud.get_node("DungeonBackMiddle").visible,
		"У фінальному бою в колоді видно одну сорочку")
	await click(hud.hand.get_child(0))
	await click(hud.hand.get_child(0))
	var defender: Button = hud.arena.staged.back()
	await hud.arena.arrivals[defender].finished
	await click(defender)
	var final_version: int = main.run.revision
	await click(hud.battle_actions.end_turn_button)
	check(main.resolving and main.run.revision == final_version and not hud.deck_motion.active_returns.is_empty(),
		"Кінець ходу очікує повернення, перш ніж почати розіграш")
	await hud.arena.settled
	await get_tree().process_frame
	await click(journal.button)
	check(main.run.phase == P.WON and "Перемога · 1 хід · HP героя 16" in journal.panel.ending.text, "Журнал зберігає підсумок перемоги")
	check("Дотик гниття" in journal.panel.rows.get_child(0).get_node("Detail/Body").text
		and "Темний ритуал перервано." in journal.panel.ending.text,
		"Журнал фінального бою називає виконану дію й перерваний ритуал")
	check(hud.demo_ending.visible and not hud.decision_popup.visible
		and hud.ending_menu.text == Localization.text("ending.main_menu"),
		"Фінал після бою оминає нагороди й зберігає кнопку головного меню")
	return main

func wait_for_hand(main: Node) -> void:
	var deadline := get_tree().create_timer(6.0)
	while deadline.time_left > 0.0 and (main.resolving or main.run.phase == P.ROLL_INTENT):
		await get_tree().process_frame

func click(button: Button) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for down in [true,false]:
		var input := InputEventMouseButton.new()
		input.position = button.get_global_rect().get_center()
		input.button_index = MOUSE_BUTTON_LEFT
		input.pressed = down
		get_viewport().push_input(input,true)
	await get_tree().process_frame


func drag(button: Button, target: Vector2, on_lift: Callable) -> void:
	await get_tree().process_frame
	var start := button.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.position = start
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	get_viewport().push_input(down, true)
	var previous := start
	var points := [start + Vector2(0, -24), target]
	for index in points.size():
		var position: Vector2 = points[index]
		var motion := InputEventMouseMotion.new()
		motion.position = position
		motion.relative = position - previous
		previous = position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(motion, true)
		await get_tree().process_frame
		if index == 0:
			on_lift.call()
	var up := InputEventMouseButton.new()
	up.position = target
	up.button_index = MOUSE_BUTTON_LEFT
	get_viewport().push_input(up, true)
	await get_tree().process_frame
