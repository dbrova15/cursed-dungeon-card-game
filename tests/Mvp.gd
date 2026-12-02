extends Node

const P := DungeonRun.Phase
var errors: Array[String] = []
var checks := 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		errors.append(label)
		push_error(label)

func _ready() -> void:
	check(GameRoot.ready_to_play, "Завантаження контенту")
	check(Registry.cards_by_id.size() == 7,"Сім карт")
	var r := DungeonRun.new()
	r.start(77)
	check(r.cards.size() == 14 and r.hero.hp == 32,"Старт")
	var deck_copy := r.battle.deck.draw_pile.duplicate()
	var face := r.face
	r.start(77)
	check(r.battle.deck.draw_pile == deck_copy and r.face == face,"Відтворюваність")
	r.finish_roll(r.roll_id-1)
	check(r.phase == P.ROLL_INTENT,"Застарілий кидок")
	r.finish_roll(r.roll_id)
	var b := r.battle
	b.deck.hand.assign(["corruption","strike","strike"])
	var before := b.deck.hand.duplicate()
	check(not b.mulligan([1,1]) and not b.mulligan([0]) and b.deck.hand == before,"Відхилена заміна")
	b.deck.draw_pile.clear()
	b.deck.discard_pile.assign(["defend"])
	check(b.mulligan([1,2]) and b.deck.hand == ["corruption","defend"] and b.deck.discard_pile == ["strike","strike"],"Порожній добір і дві копії")
	b.deck.hand.assign(["vow","vow","lunge"])
	b.block = 2
	for i in 3:
		b.prepare(0)
	check(b.hp == 25 and b.player.block == 0 and b.prepared.size() == 3, "Підготовка відкладає ефекти")
	check(b.undo(2) and b.player.energy == 1 and b.prepare(0), "Повернення карти та енергії")
	b.intent = {"damage":6,"hits":1,"block":0}
	b.end_turn()
	check(b.hp == 13 and b.block == 0 and b.player.hp == 32 and b.prepared.is_empty(), "Дві Обітниці, Випад і відповідь ворога")
	var first_result := b.turn_history[0]
	check(first_result.enemy_hp_lost == 12 and first_result.enemy_block_used == 2
		and first_result.hero_hp_lost == 0 and first_result.hero_block_used == 6, "Журнал розділяє втрати HP і поглинутий блок")
	b.player.energy = 0
	b.deck.hand.assign(["strike"])
	check(not b.prepare(0) and b.deck.hand == ["strike"],"Брак енергії")
	b.intent = Registry.get_enemy("enemy_bone_hound").actions[0]
	b.player.block = 7
	b.end_turn()
	check(b.player.hp == 25,"Подвійний удар")
	check(b.turn_history[1].hero_hp_lost == 7 and b.turn_history[1].hero_block_used == 7, "Журнал підсумовує подвійний удар")
	b.player.block = 8
	b.player.energy = 1
	b.intent = {"damage":6,"hits":1,"block":0}
	b.end_turn()
	check(b.player.block == 2,"Клятва")
	b.begin_turn(0)
	b.deck.hand.assign(["guarded_step","guarded_step","strike"])
	b.prepare(0)
	b.prepare(0)
	b.end_turn()
	check(b.next_energy == 1,"Два Кроки")
	b.begin_turn(0)
	b.deck.hand.assign(["guarded_step","strike"])
	b.prepare(0)
	b.prepare(0)
	b.end_turn()
	check(b.next_energy == 0,"Атака після Кроку")
	r.encounter("enemy_seal_warden")
	b = r.battle
	b.hp = 1
	b.apply_effects({"damage":6})
	check(b.hp == 1 and not b.seal and b.deck.discard_pile.count("corruption")==1 and r.cards.count("corruption")==1,"Перша печать")
	b.apply_effects({"damage":6})
	check(b.hp==1 and r.cards.count("corruption")==1,"Захист до кінця обміну")
	b.begin_turn(2)
	b.end_turn()
	check(r.cards.count("corruption")==2 and b.deck.discard_pile.count("corruption")==2,"Тріщина в другій фазі")
	b.apply_effects({"damage":6})
	check(b.hp==0,"Печать витрачено")
	check_boundaries()
	check_routes()
	check_ui.call_deferred()

func check_boundaries() -> void:
	for face in range(1,7):
		var roll := DungeonRun.new()
		roll.start(11)
		roll.face = face
		roll.finish_roll(roll.roll_id)
		check(roll.battle.intent == roll.battle.enemy.actions[(face-1) >> 1],"Карта на грані %d" % face)
	for guard in [9,10]:
		var probe := DungeonRun.new()
		probe.start(11)
		probe.encounter("enemy_bone_hound")
		probe.face = 5
		probe.finish_roll(probe.roll_id)
		probe.hero.block = guard
		probe.battle.end_turn()
		probe.battle.begin_turn(0)
		check(probe.hero.energy == (2 if guard==9 else 3),"Наскок проти %d блоку" % guard)
	var clash := DungeonRun.new()
	clash.start(77)
	clash.finish_roll(clash.roll_id)
	send(clash, "keep", [])
	clash.hero.hp = 1
	clash.battle.hp = 1
	clash.battle.deck.hand.assign(["strike"])
	send(clash, "card", 0)
	send(clash, "end")
	check(clash.hero.hp == 0 and clash.battle.hp == 0 and clash.phase == P.LOST, "Одночасна смертельна шкода")
	check(clash.battle.turn_history.size() == 1 and clash.battle.turn_history[0].hero_hp_lost == 1
		and clash.battle.turn_history[0].enemy_hp_lost == 1, "Журнал фіксує обидві втрати фінального ходу")
	var seal_probe := DungeonRun.new()
	seal_probe.start(77)
	seal_probe.encounter("enemy_seal_warden")
	seal_probe.finish_roll(seal_probe.roll_id)
	seal_probe.battle.hp = 10
	seal_probe.battle.prepared.assign(["empowered_strike","strike","strike"])
	seal_probe.battle.end_turn()
	var seal_result := seal_probe.battle.turn_history[0]
	check(seal_result.enemy_hp_lost == 9 and seal_result.seal_broken and seal_probe.battle.hp == 1, "Журнал рахує втрати з урахуванням Печаті")
	var r := DungeonRun.new()
	r.start(11)
	var pack := {"cards":Registry.cards_by_id, "enemies":Registry.enemies_by_id,
		"events":Registry.events_by_id, "oaths":Registry.oaths_by_id, "rewards":Registry.rewards_by_id}
	var hero := Registry.get_player_archetype("oathbearer").duplicate(true)
	hero.starting_deck[0].card_id = "missing_card"
	var diagnostic := ContentCheck.validate(pack,{"archetypes":[hero]},r.rules)
	check("missing_card" in diagnostic and "starting_deck" in diagnostic,"Діагностика невідомої карти")
	r.phase = P.TEMPLE
	r.room = 3
	r.cards.append("corruption")
	r.hero.hp = 5
	var version := r.revision
	send(r,"cleanse")
	check(r.hero.hp == 5 and r.cards.count("corruption") == 1 and r.revision == version,"Храм при 5 HP")
	r.hero.hp = 6
	send(r,"cleanse")
	check(r.hero.hp == 1 and r.cards.count("corruption") == 0 and r.room == 4,"Храм при 6 HP")
	r.finish_roll(r.roll_id)
	send(r,"keep",[])
	send(r,"escape")
	check(r.phase == P.PLAY,"Втеча від боса недоступна")
	for border in [3,4]:
		r.start(11)
		r.next_room()
		r.face = border
		r.finish_roll(r.roll_id)
		check(r.phase == (P.ROLL_INTENT if border == 3 else P.CORRIDOR),"Межа маршруту %d" % border)
	for key in ["blade","step","rest"]:
		r.start(11)
		r.phase = P.REWARD
		r.hero.hp = 31
		version = r.revision
		send(r,"reward",key)
		r.command("reward",key,version)
		var expected_count := 14 if key == "rest" else 15
		check(r.cards.size()==expected_count and r.room==1 and r.hero.hp==(32 if key=="rest" else 31),"Нагорода %s" % key)

func send(r: DungeonRun, key: String, arg: Variant = null) -> void:
	r.command(key,arg,r.revision)

func check_routes() -> void:
	var wins := 0
	var losses := 0
	var routes := {}
	for test_seed in 12:
		var r := DungeonRun.new()
		r.start(test_seed)
		for step in 550:
			match r.phase:
				P.ROLL_ROOM:
					if r.face <= r.rules.split:
						routes["hound"] = true
					r.finish_roll(r.roll_id)
				P.ROLL_INTENT: r.finish_roll(r.roll_id)
				P.MULLIGAN: send(r,"keep",[])
				P.PLAY:
					if test_seed == 0:
						send(r,"end")
					elif r.room == 0 and test_seed == 1:
						send(r,"escape")
					else:
						var index := pick_card(r)
						if index >= 0:
							send(r,"card",index)
						else:
							send(r,"end")
				P.ESCAPE:
					send(r,"cancel")
					check(r.phase == P.PLAY,"Скасування втечі")
					send(r,"escape")
					send(r,"flee")
					check(r.cards.count("corruption")==2 and r.room==1,"Ціна втечі")
				P.REWARD:
					var version := r.revision
					var hp := r.hero.hp
					send(r,"reward","rest")
					check(r.hero.hp == mini(32,hp+5),"Лікування")
					r.command("reward","rest",version)
				P.CORRIDOR:
					var choice := "shortcut" if test_seed%2 else "detour"
					routes[choice] = true
					send(r,choice)
					r.finish_roll(r.roll_id)
					check(r.hero.energy == (4 if choice == "shortcut" else 2),"Модифікатор Коридору")
				P.TEMPLE:
					if r.hero.hp > 5 and "corruption" in r.cards:
						var hp := r.hero.hp
						send(r,"cleanse")
						check(r.hero.hp == hp-5,"Очищення")
					else:
						send(r,"leave")
				P.WON,P.LOST: break
		wins += int(r.phase == P.WON)
		losses += int(r.phase == P.LOST)
		check(r.phase in [P.WON,P.LOST],"Фінал seed %d" % test_seed)
		r.start(test_seed)
		check(r.cards.size()==14 and r.hero.hp==32 and r.room==0,"Повторний старт")
	check(wins > 0 and losses > 0 and routes.size()==3,"Перемога, поразка та всі маршрути")
	print("Забіги · перемог %d, поразок %d, маршрути %s" % [wins,losses,routes.keys()])

func pick_card(r: DungeonRun) -> int:
	var chosen := -1
	var best := -100
	for i in r.battle.deck.hand.size():
		var card := Registry.get_card(r.battle.deck.hand[i])
		if card.card_type == "corruption" or card.cost > r.hero.energy:
			continue
		var score := int(card.effects.get("damage",0))
		if r.hero.block < int(r.battle.intent.damage)*int(r.battle.intent.hits) and r.hero.energy > 1:
			score += int(card.effects.get("block",0))*2
		if score > best:
			best = score
			chosen = i
	return chosen

func check_ui() -> void:
	var main := preload("res://game/Main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("Interface/HUD")
	await get_tree().process_frame
	var start: Button = hud.actions.get_child(0)
	await click(start)
	check(main.run.phase == P.ROLL_INTENT,"Клік початку забігу")
	await get_tree().create_timer(0.83).timeout
	check(hud.hand.get_child_count()==5 and main.run.phase == P.MULLIGAN,"Сигнал кубика та п’ять карт")
	await check_deal_and_mulligan(main, hud)
	var intent: Button = hud.get_node("Intent")
	var intent_title: String = main.run.battle.intent.name
	check(intent.visible and intent.get_node("Name").text == intent_title, "Оголошена карта ворога")
	check(main.run.battle.intent_description() in intent.tooltip_text, "Ефект наміру в підказці")
	check(main.run.phase == P.PLAY,"Клік підтвердження руки")
	main.run.battle.deck.hand.assign(["strike","defend","vow","strike","defend"])
	main.run.battle.block = 2
	main.refresh()
	await get_tree().process_frame
	var original_hp: int = main.run.battle.hp
	var card: Button = hud.hand.get_child(0)
	var model := Registry.get_card(main.run.battle.deck.hand[0])
	var art: TextureRect = card.get_node("Picture")
	check(is_equal_approx(art.size.y / card.size.y, 83.0 / 169.0), "Ілюстрація займає половину карти")
	check(not card.has_node("Effect") and String(model.tooltip) in card.tooltip_text, "Правила карти в підказці")
	await drag(card, Vector2(205, 454))
	check(main.run.battle.prepared.is_empty(), "Відпускання поза ареною")
	await drag(card, hud.arena.get_global_rect().get_center())
	check(main.run.hero.energy==2 and hud.hand.get_child_count()==4 and hud.arena.staged.size()==1,"Перетягування на арену")
	var row: Marker2D = hud.arena.get_node("PreparedRow")
	var dragged: Button = hud.arena.staged[0]
	var card_height := dragged.size.y * dragged.scale.y
	check(dragged.position.y == row.position.y and row.position.y + card_height <= hud.arena.size.y
		and row.position.y + card_height / 2.0 > hud.arena.size.y / 2.0, "Ряд карт ближче до гравця і в межах арени")
	check(main.run.battle.hp == original_hp, "Шкода відкладена до зіткнення")
	check(hud.get_node("Vital").text == "HP\n32/32","Живий індикатор HP")
	check(hud.get_node("Blight").text == "Скверна · 0","Лічильник Скверни в колоді")
	check(hud.get_node("Energy").text.ends_with("2"),"Енергія після розіграшу")
	check(hud.get_node("Slot5").visible and hud.hand.get_child_count() == 4,"Порожнє заглиблення після розіграшу")
	var clicked: Button = hud.hand.get_child(0)
	var origin := clicked.global_position
	clicked.pressed.connect(func():
		var launched: Button = hud.arena.staged[1]
		check(launched.global_position.is_equal_approx(origin) and hud.arena.arrivals.has(launched), "Клік запускає карту з руки")
	, CONNECT_ONE_SHOT)
	await click(clicked)
	var landing: Button = hud.arena.staged[1]
	await get_tree().create_timer(0.12).timeout
	check(landing.global_position.y < origin.y - 30.0 and hud.arena.arrivals.has(landing), "Карта проходить проміжну позицію")
	await click(hud.hand.get_child(0))
	check(hud.arena.arrivals.has(landing) and hud.arena.arrivals.size() == 2, "Наступний клік зберігає попередній політ")
	await get_tree().create_timer(hud.arena.arrival_seconds + 0.08).timeout
	check(hud.arena.arrivals.is_empty() and landing.position.y == row.position.y
		and landing.position.x > hud.arena.staged[0].position.x, "Карти приземляються в підготовлений ряд")
	await click(landing)
	check(main.run.battle.prepared.size() == 2 and main.run.hero.energy == 1, "Після приземлення карту можна повернути")
	await click(hud.hand.get_child(0))
	check(hud.arena.arrivals.size() == 1, "Остання карта ще летить перед завершенням ходу")
	var turn_version: int = main.run.revision
	var intent_position := intent.global_position
	main.run.battle.deck.draw_pile.clear()
	await click(hud.actions.get_child(1))
	check(main.resolving and main.run.revision == turn_version, "Початок зіткнення")
	check(hud.arena.arrivals.is_empty(), "Зіткнення підхоплює карту в польоті")
	var flying: Button = hud.arena.get_child(-1)
	check(not intent.visible and flying.get_node("Name").text == intent_title, "На арену летить оголошена карта")
	check(flying.global_position.distance_to(intent_position) < 8.0, "Карта летить з-під портрета ворога")
	main._on_action("end", null, turn_version)
	await get_tree().create_timer(0.41).timeout
	check(hud.deck_motion.get_child_count() == 2 and hud.hand.get_child(0).modulate.a == 0.0, "Невикористані карти летять із руки у скид")
	await get_tree().create_timer(0.44).timeout
	check(not main.resolving and main.run.revision == turn_version+1 and main.run.battle.prepared.is_empty(), "Рівно один розрахунок після анімації")
	await check_journal(main, hud)
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("Перевірок %d · помилок %d" % [checks,errors.size()])
	get_tree().quit(int(not errors.is_empty()))

func check_deal_and_mulligan(main: Node, hud: Control) -> void:
	var motion = hud.get_node("DeckMotion")
	check(main.resolving and motion.get_child_count() == 5 and hud.hand.get_child(0).modulate.a == 0.0, "Стартова рука летить сорочкою догори")
	var draw_top: TextureRect = hud.get_node("DrawIcon")
	check(draw_top.visible and hud.get_node("DrawMiddle").visible and hud.get_node("DrawBottom").visible
		and motion.get_child(0).texture == draw_top.texture, "Колода показує справжню сорочку й шари")
	await get_tree().create_timer(0.62).timeout
	check(not main.resolving and motion.get_child_count() == 0 and hud.hand.get_child(4).modulate.a == 1.0, "Роздача відкриває усі карти")
	var selected: Button = hud.hand.get_child(0)
	await click(selected)
	await click(hud.hand.get_child(3))
	var before: int = main.run.battle.deck.draw_pile.size()
	await click(hud.actions.get_child(0))
	check(main.resolving and motion.get_child_count() == 2 and selected.modulate.a == 0.0, "Обрані карти летять у скид")
	await get_tree().create_timer(0.35).timeout
	check(main.resolving and motion.get_child_count() == 2 and hud.hand.get_child(4).modulate.a == 0.0, "Колода роздає дві карти заміни")
	await get_tree().create_timer(0.47).timeout
	check(not main.resolving and hud.hand.get_child_count() == 5 and hud.hand.get_child(4).modulate.a == 1.0
		and main.run.battle.deck.draw_pile.size() == before - 2, "Стартова заміна відкриває добрані карти")

func check_journal(main: Node, hud: Control) -> void:
	var journal = hud.get_node("BattleJournal")
	check(journal.summary.visible and "Хід 1" in journal.summary.text and not hud.info.visible, "Підсумок в інформаційній рамці")
	var hero_block: Label = journal.get_node("Floats/HeroBlock")
	var enemy_block: Label = journal.get_node("Floats/EnemyBlock")
	check(hero_block.text == "3 заблоковано" and enemy_block.text == "2 заблоковано", "Спливають цифри блоку обох сторін")
	var midpoint := hud.size / 2.0
	check(hero_block.global_position.x < midpoint.x and hero_block.global_position.y > midpoint.y
		and enemy_block.global_position.x > midpoint.x and enemy_block.global_position.y < midpoint.y, "Цифри прив’язані до кутів сторін")
	check("Ворог заблокував 2" in journal.summary.text
		and journal.summary.get_visible_line_count() == journal.summary.get_line_count(), "Підсумок вміщує блок обох сторін")
	await click(journal.button)
	check(journal.panel.visible and "Хід 1" in journal.history.text and "Ворог заблокував 2" in journal.history.text, "Журнал зберігає блок ворога")
	await click(journal.get_node("HistoryPanel/Column/Header/Close"))
	check(not journal.panel.visible, "Журнал закривається")
	await get_tree().create_timer(journal.summary_timer.time_left + 0.1).timeout
	check(not journal.summary.visible and hud.info.visible and "Перетягніть" in hud.info.text, "Підказка повертається після підсумку")
	check(main.run.battle.round_number == 2 and hud.hand.get_child_count() == 5
		and hud.hand.get_child(4).modulate.a == 1.0, "Наступна роздача поповнює руку зі скиду")
	main.run.hero.hp = 1
	main.run.hero.block = 0
	await click(hud.actions.get_child(1))
	await get_tree().create_timer(0.87).timeout
	await click(journal.button)
	check(main.run.phase == P.LOST and "Поразка · Ходів 2 · HP героя 0" in journal.history.text, "Журнал зберігає підсумок поразки")
	await click(hud.actions.get_child(0))
	check(not journal.panel.visible and journal.battle.turn_history.is_empty(), "Новий забіг очищає журнал і закриває панель")
	var absorbed := DungeonBattle.TurnResult.new()
	absorbed.enemy_block_used = 6
	journal.show_floats(absorbed)
	check(enemy_block.text == "6 заблоковано" and journal.get_node("Floats/Enemy").text.is_empty(), "Повний блок ворога видно без втрати HP")
	await get_tree().create_timer(1.38).timeout
	main.run.room = 4
	main.run.encounter("enemy_seal_warden")
	main.run.face = 1
	main.run.finish_roll(main.run.roll_id)
	main.run.command("keep", [], main.run.revision)
	main.run.battle.seal = false
	main.run.battle.hp = 1
	main.run.battle.deck.hand.assign(["strike"])
	main.refresh()
	await click(hud.hand.get_child(0))
	await click(hud.actions.get_child(0))
	await get_tree().create_timer(0.87).timeout
	await click(journal.button)
	check(main.run.phase == P.WON and "Перемога · Ходів 1 · HP героя 16" in journal.history.text, "Журнал зберігає підсумок перемоги")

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


func drag(button: Button, target: Vector2) -> void:
	await get_tree().process_frame
	var start := button.get_global_rect().get_center()
	var down := InputEventMouseButton.new()
	down.position = start
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	get_viewport().push_input(down, true)
	var previous := start
	for position in [start + Vector2(0,-24), target]:
		var motion := InputEventMouseMotion.new()
		motion.position = position
		motion.relative = position - previous
		previous = position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(motion, true)
		await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.position = target
	up.button_index = MOUSE_BUTTON_LEFT
	get_viewport().push_input(up, true)
	await get_tree().process_frame
