extends RefCounted

const P := DungeonRun.Phase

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
	run.battle.deck.hand.assign(["dark_resolve","empowered_defend","guarded_step","restrained_step","step_back","oath_strike","forbidden_technique"])
	main.refresh()
	await tree.process_frame
	var previous_end := 0.0
	var fits := true
	for card: Button in hud.hand.get_children():
		var rect := card.get_global_rect()
		fits = fits and bounds.encloses(rect) and rect.position.x >= previous_end
		previous_end = rect.end.x
	check.call(fits and hud.hand.get_child_count() == 7, "Сім карт руки доступні без перекриття у 1280×720")
	await click.call(hud.hand.get_child(0))
	check.call(run.battle.prepared == ["dark_resolve"] and hud.hand.get_child_count() == 6, "Нульова карта із семикарткової руки готується кліком")

	run.route[1] = {"kind":"event","id":"bone_altar","risky":false}
	run.next_room()
	run.hero.hp = 3
	main.refresh()
	await tree.process_frame
	var panel = hud.choice_panel
	var sacrifice: Button = panel.choices.get_child(0)
	check.call(sacrifice.disabled and "Потрібно щонайменше 4 HP" in sacrifice.text and bounds.encloses(sacrifice.get_global_rect()),
		"UI Вівтаря показує справжню відмову з повним текстом")
	run.hero.hp = 32
	run.phase = P.REWARD
	run.reward_source = "diary"
	run.reward_ids.assign(["purified_vow","bitter_potion","forbidden_ritual"])
	run.add_corruption(6)
	main.refresh()
	await tree.process_frame
	var panel_bounds: Rect2 = panel.get_global_rect()
	var display_fits: bool = bounds.encloses(panel_bounds) and panel_bounds.end.y <= hud.info.get_global_rect().position.y
	for column: VBoxContainer in panel.rewards.get_children():
		for child: Control in column.get_children():
			display_fits = display_fits and bounds.encloses(child.get_global_rect())
	var bitter: Label = panel.rewards.get_child(1).get_child(1)
	check.call(display_fits and "0 HP" in bitter.text, "Три нагороди та нуль лікування доступні у 1280×720")
	var before := run.reward_ids.duplicate()
	await click.call(panel.rewards.get_child(0).get_child(0))
	await tree.process_frame
	var last: Button = panel.target_list.get_child(-1)
	panel.target_scroll.ensure_control_visible(last)
	await tree.process_frame
	var clipped: Rect2 = panel.target_scroll.get_global_rect()
	check.call(run.phase == P.TARGET and clipped.intersects(last.get_global_rect())
		and bounds.encloses(panel.confirm.get_global_rect()) and panel.confirm.disabled, "Довгий список цілей прокручується до останньої карти")
	await click.call(last)
	check.call(not panel.confirm.disabled, "Після вибору прокрученої карти підтвердження доступне")
	await click.call(panel.back)
	check.call(run.phase == P.REWARD and run.reward_ids == before and run.hero.hp == 32, "Назад у HUD відновлює ту саму пропозицію")
	await verify_reward_art(main, panel)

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
		check.call(panel.rewards.get_child_count() == group.size(), "Кількість карт у пропозиції · " + group[0])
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
