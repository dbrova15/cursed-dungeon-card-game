extends "res://tests/CombatAnimationReferenceMvp.gd"

const MOTIONS := preload("res://game/ui/combat_vfx/battle_motion_catalog.tres")
const Level := preload("res://game/run/maze/MazeLevel.gd")
const PRIEST := "enemy_bone_priest"
const HOUND := "enemy_bone_hound"
const VISUAL_CARDS := ["lab_break_stance", "guarded_step", "lab_decisive_charge", "dark_resolve"]
const VISUAL_ENEMIES := {
	GUARD: [2, 4], HOUND: [0, 2], SLAVE: [1, 2], "enemy_catacomb_whisper": [0, 2],
	"enemy_fallen_acolyte": [2, 3], PRIEST: [2, 4],
}

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	Localization.apply_locale("en" if "en" in args else "uk")
	for arg in args:
		if arg.begins_with("frames=") and DisplayServer.get_name() != "headless":
			capture_dir = arg.trim_prefix("frames=")
			DirAccess.make_dir_recursive_absolute(capture_dir)
	if "video" in args:
		_make_labels()
	var visual := labels != null or not capture_dir.is_empty()
	var focus := visual and "focus" in args
	var full_catalog := not visual or "all" in args
	shell = Shell.instantiate()
	shell.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(shell)
	await get_tree().process_frame
	_verify_mapping()
	for id: String in MOTIONS.cards:
		if (full_catalog or id in VISUAL_CARDS) and (not focus or id == "guarded_step"):
			await _verify_card(id)
	for enemy_id: String in MOTIONS.enemies:
		var enemy := Registry.get_enemy(enemy_id)
		for slot in enemy.actions.size():
			if not full_catalog and slot not in VISUAL_ENEMIES[enemy_id]:
				continue
			if focus and (enemy_id != PRIEST or slot != 4):
				continue
			await _verify_enemy(enemy_id, slot, int(enemy.seal))
			if enemy_id == PRIEST and (full_catalog or slot == 2 or focus):
				await _verify_enemy(enemy_id, slot, 0)
	if not visual:
		await _verify_enemy(HOUND, 0, 0, true)
		await _verify_enemy(GUARD, 4, 0, true)
		await _verify_enemy(PRIEST, 4, 0, true)
		await _verify_bonus_cases()
		await _verify_receipts()
		await _verify_escape()
	shell.menu_music.stop()
	shell.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("Каталог бойових анімацій · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func _verify_mapping() -> void:
	var signatures := {}
	for id: String in Registry.cards_by_id:
		var card := Registry.get_card(id)
		if card.card_type == "corruption":
			check(not MOTIONS.cards.has(id), "Скверна відгукується на додавання до колоди")
			continue
		var motion: Resource = MOTIONS.cards.get(id)
		if check(motion != null, id + " має профіль"):
			var signature := str([motion.form, motion.axis, motion.force, motion.recoil])
			check(not signatures.has(signature), id + " має власний рух")
			signatures[signature] = true
	check(signatures.size() == MOTIONS.cards.size() and signatures.size() == 19, "Точне покриття 19 карт")
	var total := 0
	for id: String in Registry.enemies_by_id:
		var count: int = Registry.get_enemy(id).actions.size()
		check(MOTIONS.enemies.get(id, []).size() == count, id + " має профілі всіх намірів")
		for slot in count:
			if check(MOTIONS.enemy_motion(id, slot) != null, "%s · слот %d" % [id, slot + 1]):
				total += 1
	check(MOTIONS.enemies.size() == 6 and total == 30, "Шість ворогів і 30 намірів")

func _verify_card(id: String) -> void:
	var order: Array[String] = [id]
	if id == "restrained_step" or id == "vow":
		order.append("strike")
	if id == "oath_strike":
		order.push_front("lab_decisive_charge")
	var face := 2 if id == "lunge" else 1
	if not _open_fight(GUARD, face, 28, 0, order):
		return
	if id == "lab_interrupting_strike":
		screen.run.battle.create_preparation()
		screen.run.battle.preparation.create({"damage": 4}, 1)
	var hud = screen.hud
	_caption_case("card-" + id, ContentText.title("card", id))
	await _prepare(order, false)
	var forecast := BattlePreview.calculate(screen.run.battle, [], true)
	check(forecast.result.card_effects.size() == order.size(), id + " · порядок прогнозу")
	await _activate(hud.battle_actions.end_turn_button)
	if await _visual_contact("card-" + id):
		var result: DungeonBattle.TurnResult = hud.journal.active_summary
		var index := order.find(id)
		check(index < result.card_effects.size() and result.card_effects[index].id == id, id + " · порядок результату")
		check(result.card_effects == forecast.result.card_effects, id + " · ефект відповідає прогнозу")
		var motion = hud.guardian_reference
		check(motion.cards.motion_offsets(result)[index] == MOTIONS.cards[id].recoil, id + " · власна віддача")
		if id in ["dark_resolve", "forbidden_technique"]:
			check(result.corruption_gained > 0 and motion.feedback.blight > 0, id + " · відгук Скверни")
	await _close_fight()

func _verify_enemy(enemy_id: String, slot: int, seal: int, lethal := false) -> void:
	var order: Array[String] = []
	if not lethal:
		order.assign(["defend", "vow", "strike"])
	var hp := int(Registry.get_enemy(enemy_id).hp)
	var guard_block := 4 if not lethal and enemy_id == PRIEST and slot == 4 else 0
	if not _open_fight(enemy_id, slot + 1, hp, guard_block, order, seal):
		return
	var battle := screen.run.battle
	if lethal:
		screen.run.hero.hp = 1
	if enemy_id == "enemy_fallen_acolyte":
		battle.intent = EnemyIntent.snapshot(battle.enemy.actions[slot], 0, true, false)
	screen.refresh()
	var key := "%s-%d-%d" % [enemy_id, slot + 1, seal]
	var title := ContentText.title("enemy", enemy_id) + " · " + ContentText.intent(enemy_id, slot)
	if enemy_id == PRIEST:
		title += " · I" if seal == 1 else " · II"
	_caption_case(key, title)
	await _prepare(order, false)
	var hud = screen.hud
	var variant = hud.guardian_reference.enemy
	await _activate(hud.battle_actions.end_turn_button)
	if await _visual_contact(key):
		var result: DungeonBattle.TurnResult = hud.journal.active_summary
		check(result.intent_slot == slot, key + " · фактичний слот")
		check(variant.profile == MOTIONS.enemy_motion(enemy_id, slot), key + " · профіль за ворогом і слотом")
		var count := 1 if lethal else int(battle.enemy.actions[slot].hits)
		check(variant.impacts.size() == count, key + " · кількість фактично виконаних ударів")
		if lethal:
			check(screen.run.hero.hp == 0 and not hud.guardian_reference.victorious, key + " · смертельний перший контакт")
		if enemy_id == PRIEST and slot == 2:
			check(is_equal_approx(variant.strength, 1.21 if seal == 0 else 1.0), key + " · інтенсивність за початковою фазою")
		if enemy_id == GUARD and slot == 3 or enemy_id == HOUND and slot == 3 or enemy_id == PRIEST and slot == 3:
			check(variant.prepared and variant.gained_block > 0, key + " · фактична підготовка й блок")
		if enemy_id == SLAVE and slot == 2 or enemy_id == PRIEST and slot == 4 or enemy_id == "enemy_catacomb_whisper" and slot == 2:
			check(variant.is_specialized(), key + " · спеціалізований контакт без другого шару")
	await _close_fight()

func _verify_bonus_cases() -> void:
	if not _open_fight(GUARD, 1, 28, 4, ["vow", "vow", "strike"]):
		return
	var hud = screen.hud
	await _prepare(["vow", "vow", "strike"], true)
	check(hud.guardian_reference.vow.links == [Vector2i(0, 2), Vector2i(1, 2)], "Обидві Обітниці мають одну ціль")
	var report: DungeonBattle.TurnResult = BattlePreview.calculate(screen.run.battle, [], true).result
	check(report.attacks[0].empower == 6, "Атака отримала сумарні +6")
	var before := TranslationServer.get_locale()
	shell.open_pause()
	Localization.apply_locale("en")
	shell.resume_run()
	check(hud.guardian_reference.vow.links.size() == 2, "Пауза й зміна мови зберігають обидва зв’язки")
	Localization.apply_locale(before)
	shell.return_to_menu()
	await get_tree().process_frame

func _verify_receipts() -> void:
	if not _open_fight(GUARD, 1, 28, 0, ["guarded_step", "step_back", "dark_resolve"]):
		return
	var hud = screen.hud
	var run := screen.run
	var reference = hud.guardian_reference
	check(reference.shield_style.texture.get_width() == 384 and reference.catalog == MOTIONS,
		"HUD прив’язав погоджену текстуру та каталог")
	check(_inspector_has(reference, "dust_strength") and _inspector_has(reference.shield_style, "rim_uv")
		and _inspector_has(MOTIONS.cards.strike, "recoil"), "Профілі, пил і точка контакту доступні в Inspector")
	await _prepare(["guarded_step", "step_back", "dark_resolve"], true)
	var next: Dictionary = BattlePreview.calculate(run.battle, [], true).next_turn
	check(int(next.bonus_draw) > 0 and int(next.energy) > run.hero.energy_max, "Прогноз містить доступні добір і енергію")
	await _activate(hud.battle_actions.end_turn_button)
	check(await _wait_for(func(): return not screen.resolving), "Обмін з підсиленням завершено")
	if run.phase == PHASE.ROLL_INTENT:
		screen.get_node("Board").cancel_roll()
		run.finish_roll(run.roll_id)
		screen.refresh()
	check(run.phase == PHASE.PLAY and reference.stage == reference.Stage.RECEIVED,
		"На наступному ході є окремий відгук")
	check(reference.feedback.drawn == int(run.battle.turn_start.bonus_drawn) and reference.feedback.drawn == int(next.bonus_draw)
		and reference.feedback.energy == int(run.battle.turn_start.energy_delta), "Відгуки спираються на фактично отримані бонуси")
	shell.return_to_menu()
	await get_tree().process_frame

func _inspector_has(object: Object, property: StringName) -> bool:
	return object.get_property_list().any(func(entry: Dictionary) -> bool:
		return entry.name == property and (int(entry.usage) & PROPERTY_USAGE_EDITOR) != 0
	)

func _verify_escape() -> void:
	if not _open_fight(GUARD, 1, 28, 0, ["vow", "strike"]):
		return
	var hud = screen.hud
	var run := screen.run
	if run.maze != null:
		run.maze.enter(run.maze.links[run.maze.current_id][0])
		run.maze.room().resolution = Level.Resolution.RESOLVING
		run.maze.start_attempt(GUARD)
	check(run.can_escape(), "У сценарії відступу є доступна сусідня кімната")
	await _prepare(["vow", "strike"], true)
	check(hud.guardian_reference.vow.links.size() == 1, "Перед відступом зв’язок активний")
	hud.action.emit("escape", null, run.revision)
	check(run.phase == PHASE.ESCAPE and hud.guardian_reference.vow.links.is_empty(),
		"Діалог відступу прибирає активний зв’язок")
	hud.action.emit("cancel", null, run.revision)
	check(run.phase == PHASE.PLAY and hud.guardian_reference.vow.links.size() == 1,
		"Повернення до бою відновлює чинний прогноз")
	hud.action.emit("escape", null, run.revision)
	hud.action.emit("flee", null, run.revision)
	var ending = hud.battle_conclusion_effects
	check(run.phase != PHASE.PLAY and not hud.guardian_reference.victorious and ending.mode == ending.Mode.IDLE,
		"Відступ обходиться без анімації перемоги")
	shell.return_to_menu()
	await get_tree().process_frame

func _visual_contact(id: String) -> bool:
	var hud = screen.hud
	var arrived := await _wait_for(func(): return hud.guardian_reference.stage == hud.guardian_reference.Stage.CONTACT)
	if not check(arrived and hud.journal.active_summary != null, id + " · підсумок і контакт"):
		return false
	if not capture_dir.is_empty():
		await get_tree().create_timer(0.12).timeout
		await _capture(id)
		if hud.guardian_reference.enemy.impacts.size() > 1:
			await get_tree().create_timer(0.15).timeout
			await _capture(id + "-second")
	return true

func _close_fight() -> void:
	check(await _wait_for(func(): return not screen.resolving), "Обмін завершено й керування доступне")
	var fx = screen.hud.guardian_reference
	check(fx.stage == fx.Stage.IDLE and fx.enemy.profile == null, "Ефекти прибрано після скиду")
	if labels != null:
		await get_tree().create_timer(0.23).timeout
	shell.return_to_menu()
	await get_tree().process_frame

func _caption_case(id: String, title: String) -> void:
	if labels != null:
		labels.text = title
		print("VIDEO %s %d" % [id, Engine.get_process_frames()])
