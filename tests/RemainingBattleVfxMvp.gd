extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const RunView := preload("res://game/RunScreen.tscn")
const Sequence := preload("res://game/ui/EnemySequenceEffects.gd")
const Conclusion := preload("res://game/ui/BattleConclusionEffects.gd")
const Phase := DungeonRun.Phase
const ACOLYTE := "enemy_fallen_acolyte"
const SLAVE := "enemy_forgotten_slave"
const PRIEST := "enemy_bone_priest"
const GUARD := "enemy_rotting_guard"
const LIMIT_MS := 9000

var checks := 0
var failures := 0
var capture_path := ""
var shell: Node
var screen: RunScreen

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and DisplayServer.get_name() != "headless":
		capture_path = args[0]
		DirAccess.make_dir_recursive_absolute(capture_path)
	var locale := TranslationServer.get_locale()
	if args.size() > 1 and args[1] in Localization.LOCALES:
		Localization.apply_locale(args[1])
	shell = Shell.instantiate()
	add_child(shell)
	await get_tree().process_frame
	await verify_breach(11, 3, 2, 4)
	await verify_breach(1, 0, 0, 6)
	await verify_breach(0, 5, 5, 1, true)
	await verify_curse(true, 32, 8, 2, 5, 2)
	await verify_curse(true, 32, 10, 2, 5, 0)
	await verify_curse(false, 32, 0, 2, 0, 6)
	await verify_curse(true, 4, 0, 1, 0, 4)
	await verify_conclusion(PRIEST, true, 32, Conclusion.Mode.SEAL)
	await verify_conclusion(PRIEST, false, 32, Conclusion.Mode.VICTORY)
	await verify_conclusion(GUARD, false, 1, Conclusion.Mode.IDLE)
	await verify_conclusion(GUARD, false, 32, Conclusion.Mode.VICTORY, true)
	await verify_enemy_block_float(ACOLYTE, 8, false)
	await verify_enemy_block_float(ACOLYTE, 8, true)
	await verify_enemy_block_float(SLAVE, 6, true)
	Localization.apply_locale(locale)
	shell.menu_music.stop()
	shell.menu_click.stop()
	shell.queue_free()
	await get_tree().create_timer(0.12).timeout
	print("Анімації бою й нагороди · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_breach(initial_block: int, destroyed: int, second_absorbed: int, loss: int, crowded := false) -> void:
	if not open_fight(SLAVE, 3, true, 32, initial_block, 24):
		return
	var hud = screen.hud
	if crowded:
		screen.run.battle.deck.hand.assign(["defend", "guarded_step", "defend"])
		screen.refresh()
		for card in 3:
			hud.hand.get_child(0).pressed.emit()
		check(hud.arena.staged.size() == 3, "На арені три підготовлені карти")
	var sequence: Sequence = hud.enemy_sequence_effects
	hud.battle_actions.end_turn_button.pressed.emit()
	check(await wait_for(func(): return sequence.stage == Sequence.Stage.APPROACH), "Ланцюг натягується до контакту")
	if check(await wait_for(func(): return sequence.current_impact == 0), "Відтворюється перший удар Раба"):
		var result: DungeonBattle.TurnResult = screen.hud.journal.active_summary
		var first_absorbed := 6 if crowded else mini(6, initial_block)
		check(result.incoming_impacts.size() == 2 and result.incoming_impacts[0].blocked == first_absorbed
			and result.incoming_impacts[1] == {"blocked": second_absorbed, "hp_lost": loss, "broken_before": destroyed},
			"Записи відрізняють поглинання, втрату блоку й рану")
		check(not sequence.breach_label.visible, "Позначки пролому ще немає під час першого удару")
		if destroyed > 0:
			shell.open_pause()
			var elapsed := sequence.elapsed
			await get_tree().create_timer(0.12).timeout
			check(get_tree().paused and is_equal_approx(sequence.elapsed, elapsed),
				"Пауза зупиняє ланцюг між ударами")
			shell.resume_run()
	if check(await wait_for(func(): return sequence.current_impact == 1), "Відтворюється другий удар Раба"):
		check(sequence.breach_label.visible == (destroyed > 0), "Позначка відповідає фактичному пролому")
		if destroyed > 0:
			check(sequence.breach_label.text.contains("−%d" % destroyed), "Показано фактичну кількість зруйнованого блоку")
			var label_rect := sequence.breach_label.get_global_rect()
			var row := hud.arena.get_node("ClashIntent") as Control
			var bottom := row.get_global_rect().end.y
			for card: Control in hud.arena.staged:
				bottom = maxf(bottom, card.get_global_rect().end.y)
			check(label_rect.position.y > bottom and get_viewport().get_visible_rect().encloses(label_rect),
				"Напис пролому міститься під усіма картами й у межах кадру")
			if crowded:
				await capture("slave-breach-crowded")
	await finish_exchange()

func verify_curse(seal: bool, hp: int, block_amount: int, expected: int, first_blocked: int, last_lost: int) -> void:
	if not open_fight(PRIEST, 5, seal, hp, block_amount, 30):
		return
	var sequence: Sequence = screen.hud.enemy_sequence_effects
	screen.hud.battle_actions.end_turn_button.pressed.emit()
	if check(await wait_for(func(): return sequence.current_impact == 0), "Перша хвиля Жреця доходить до героя"):
		var result: DungeonBattle.TurnResult = screen.hud.journal.active_summary
		check(result.incoming_impacts.size() == expected and result.incoming_impacts[0].blocked == first_blocked
			and result.incoming_impacts.back().hp_lost == last_lost, "Хвилі спираються на фактичні удари фази")
		check(not sequence.clouds[1].visible, "Друга хвиля не випереджає першу")
		check(screen.hud.battle_conclusion_effects.mode == Conclusion.Mode.IDLE,
			"Звичайне зіткнення не розбиває оправу портрета")
	if expected == 2:
		check(await wait_for(func(): return sequence.current_impact == 1 and sequence.clouds[1].visible),
			"Друга хвиля виходить окремо")
		if seal and block_amount == 8:
			await get_tree().create_timer(0.08).timeout
			await capture("priest-curse")
		elif seal and last_lost == 0:
			await get_tree().create_timer(0.10).timeout
			await capture("priest-curse-full-block")
	else:
		check(await wait_for(func(): return sequence.elapsed >= sequence.hit_interval), "Минає запланований час другого удару")
		check(not sequence.clouds[1].visible, "Після смертельної першої хвилі другої немає")
	await finish_exchange()

func verify_conclusion(enemy: String, seal: bool, hp: int, mode: Conclusion.Mode, reward := false) -> void:
	var face := 4 if enemy == PRIEST else 1
	if not open_fight(enemy, face, seal, hp, 0, 2):
		return
	var hud = screen.hud
	var ending: Conclusion = hud.battle_conclusion_effects
	hud.hand.get_child(0).pressed.emit()
	hud.battle_actions.end_turn_button.pressed.emit()
	check(await wait_for(func(): return hud.journal.active_summary != null), "Підтверджено підсумок бою")
	check(ending.mode == mode, "Ефект відповідає результату · %s" % Conclusion.Mode.keys()[mode])
	match mode:
		Conclusion.Mode.SEAL:
			check(screen.run.battle.hp == 11 and not screen.run.battle.seal and screen.run.phase == Phase.ROLL_INTENT,
				"Печатка відновлює 11 HP і переводить Жерця до другої фази")
			await get_tree().create_timer(0.12).timeout
			await capture("priest-seal")
		Conclusion.Mode.VICTORY:
			check(screen.run.battle.hp == 0 and screen.run.hero.hp > 0, "Уламки тільки після перемоги")
			await get_tree().create_timer(0.15).timeout
			await capture("final-blow" if enemy == PRIEST else "guard-victory")
		Conclusion.Mode.IDLE:
			check(screen.run.hero.hp == 0 and screen.run.battle.hp == 0 and screen.run.phase == Phase.LOST,
				"Одночасна загибель завершується поразкою без уламків")
	await idle()
	if mode == Conclusion.Mode.SEAL:
		check(screen.enemy_intro.visible, "Після зламу є штатне вікно «Одержимий»")
	if reward:
		await verify_reward()
	shell.return_to_menu()

func verify_enemy_block_float(enemy: String, gained: int, defeated: bool) -> void:
	if not open_fight(enemy, 4, false, 32, 0, 2 if defeated else 24):
		return
	var hud = screen.hud
	var journal = hud.journal
	var battle := screen.run.battle
	hud.hand.get_child(0).pressed.emit()
	hud.battle_actions.end_turn_button.pressed.emit()
	if check(await wait_for(func(): return journal.active_summary != null), "Отримано результат захисного наміру"):
		var result: DungeonBattle.TurnResult = journal.active_summary
		var indicator: Label = journal.get_node("Floats/EnemyBlockGained")
		check((battle.hp == 0) == defeated and result.enemy_block_gained == gained,
			"Результат містить фактично отриманий блок навіть при добиванні")
		check(indicator.is_visible_in_tree() == (not defeated), "Напис про новий блок видно лише для живого ворога")
		var shot := "%s-%s" % [enemy.trim_prefix("enemy_"), "defeated" if defeated else "alive"]
		if not capture_path.is_empty():
			await get_tree().create_timer(0.24).timeout
			await capture(shot + "-contact")
		journal.toggle_history()
		var row: Control = journal.panel.rows.get_child(0)
		row.get_node("Toggle").button_pressed = true
		var details: Label = row.get_node("Detail/Body")
		var key := "journal.enemy_block_last" if defeated else "journal.enemy_block_gained"
		var entry := Localization.text(key, {"enemy": ContentText.title("enemy", enemy), "count": gained})
		check(details.is_visible_in_tree() and details.text.contains(entry), "Розгорнутий журнал показує отриманий блок")
		await capture(shot + "-journal")
		journal.toggle_history()
	await finish_exchange()

func verify_reward() -> void:
	var rewards = screen.hud.decision_popup.rewards
	if not check(screen.run.phase == Phase.REWARD and rewards.visible and rewards.get_child_count() > 0,
			"Відкрився штатний вибір нагороди"):
		return
	check(reward_sheens(rewards).is_empty(), "Закриті нагороди не блимають")
	var card_count := screen.run.cards.size()
	var selected_index := -1
	for column in rewards.get_children():
		var card := column.get_child(0) as Button
		if not card.disabled:
			selected_index = column.get_index()
			card.pressed.emit()
			break
	if not check(selected_index >= 0, "Є доступна закрита нагорода"):
		return
	if not check(await wait_for(func(): return reward_sheens(rewards).size() == 1), "Відблиск належить одній відкритій карті"):
		return
	check(screen.run.cards.size() == card_count and screen.run.phase == Phase.REWARD,
		"Розкриття з відблиском не підтверджує нагороду")
	var sheen := reward_sheens(rewards)[0] as ColorRect
	check(sheen.get_parent().get_parent().get_index() == selected_index, "Відблиск тільки на лиці вибраної нагороди")
	var surface := sheen.material as ShaderMaterial
	shell.open_pause()
	var progress: float = surface.get_shader_parameter("progress")
	await get_tree().create_timer(0.12).timeout
	check(get_tree().paused and is_instance_valid(sheen) and is_equal_approx(surface.get_shader_parameter("progress"), progress),
		"Пауза зупиняє відблиск нагороди")
	shell.resume_run()
	if not capture_path.is_empty():
		await get_tree().create_timer(0.22).timeout
		await capture("reward-sheen")
	check(await wait_for(func(): return reward_sheens(rewards).is_empty()), "Відблиск повністю згасає")
	check(screen.run.phase == Phase.REWARD and screen.run.cards.size() == card_count,
		"Нагорода продовжує чекати підтвердження")

func reward_sheens(rewards: Control) -> Array[Node]:
	return rewards.find_children("RewardSheen", "ColorRect", true, false)

func open_fight(enemy: String, face: int, seal: bool, hp: int, block_amount: int, enemy_hp: int) -> bool:
	screen = RunView.instantiate()
	shell.add_child(screen)
	var run := screen.run
	if not check(run.start(19, "hardcore"), "Запустився звичайний забіг"):
		return false
	shell.install_battle(screen)
	screen.enemy_intro.continue_button.pressed.emit()
	screen.get_node("Board").cancel_roll()
	run.encounter(enemy)
	run.battle.seal = seal
	run.battle.hp = enemy_hp
	run.face = face
	run.finish_roll(run.roll_id)
	if run.phase == Phase.MULLIGAN:
		run.command("keep", [], run.revision)
	run.battle.deck.hand.assign(["strike", "defend"])
	run.hero.hp = hp
	run.hero.block = block_amount
	screen.refresh()
	return true

func finish_exchange() -> void:
	await idle()
	check(not screen.hud.enemy_sequence_effects.visible, "Ефект відповіді прибрано до наступної дії")
	shell.return_to_menu()

func idle() -> void:
	check(await wait_for(func(): return not screen.resolving), "Штатний обмін завершився")

func wait_for(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + LIMIT_MS
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return predicate.call()

func capture(label: String) -> void:
	if capture_path.is_empty():
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	check(img.save_png(capture_path.path_join(label + ".png")) == OK, "Збережено кадр · " + label)

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
	return ok
