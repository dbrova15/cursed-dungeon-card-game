extends "res://tests/AdditionalAudioMvp.gd"

const HOUND := "enemy_bone_hound"

func verify_scenarios() -> void:
	await verify_chain_lunge_mix(false)
	await verify_chain_lunge_mix(true)
	await verify_bash_and_bite()
	await verify_hero_hurt(false)
	await verify_hero_hurt(true)
	await verify_acolyte_curse(false)
	await verify_acolyte_curse(true)
	await verify_acolyte_victory()
	await verify_cards(false)
	await verify_cards(true)
	await verify_cards(true, 1)
	await verify_cards(true, 3, true)
	await verify_battle_victory(true)
	await verify_battle_victory(false)
	await verify_diary("leave", false)
	await verify_diary("read", false)
	await verify_diary("read", true)
	await verify_stream("drink", true)
	await verify_stream("drink", false, true)
	await verify_stream("detour", true)
	await verify_stream("drink", true, false, true)

func verify_chain_lunge_mix(stop_during_duck: bool) -> void:
	var screen := await ready_to_exchange(SLAVE, 0)
	var audio := screen.run_audio
	var battle := screen.run.battle
	var sword_swing: AudioStreamPlayer = screen.hud.arena.sword_swing
	battle.prepared.assign(["lab_break_stance", "strike"])
	screen.run.hero.block = 30
	var normal_level: float = audio.shield_bash.volume_db
	var chain_level: float = audio.chain_lunge.volume_db
	var swing_level := sword_swing.volume_db
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.shield_bash.playing)
		and not audio.chain_lunge.playing and is_equal_approx(audio.shield_bash.volume_db, normal_level),
		"Розгін тарана звучить на штатному рівні до ривка кайданами")
	check(await wait_until(func() -> bool: return sword_swing.playing)
		and audio.chain_lunge.playing and audio.shield_bash.playing
		and battle.turn_history.is_empty()
		and is_equal_approx(audio.shield_bash.volume_db, normal_level + audio.shield_bash_duck_db)
		and is_equal_approx(audio.chain_lunge.volume_db, chain_level)
		and is_equal_approx(sword_swing.volume_db, swing_level),
		"При ривку й замаху приглушено тільки хвіст тарана")
	if stop_during_duck:
		screen.stop_audio()
		check(not audio.shield_bash.playing and is_equal_approx(audio.shield_bash.volume_db, normal_level),
			"Закриття аудіо повертає штатний рівень тарана")
		return
	shell.open_pause()
	await get_tree().create_timer(0.20).timeout
	check(audio.chain_lunge.stream_paused and audio.shield_bash.stream_paused
		and is_equal_approx(audio.shield_bash.volume_db, normal_level + audio.shield_bash_duck_db),
		"Пауза зберігає приглушення і позицію звуків")
	shell.resume_run()
	check(await wait_until(func() -> bool: return is_equal_approx(audio.shield_bash.volume_db, normal_level)),
		"Рівень тарана відновлюється після ривка")

func verify_bash_and_bite() -> void:
	var screen := await ready_to_exchange(HOUND, 0)
	var audio := screen.run_audio
	var battle := screen.run.battle
	battle.prepared.assign(["lab_break_stance"])
	battle.block = 30
	screen.run.hero.block = 30
	for cue: AudioStreamPlayer in [audio.hero_hurt, audio.shield_bash, audio.preparation_interrupt,
			audio.double_bite, audio.vow, audio.battle_victory, audio.diary_appear, audio.diary_read]:
		check_pcm(cue.stream)
		check(cue.bus == &"SFX", "Шина SFX · " + cue.name)
	check(not audio.double_bite.playing and not audio.shield_bash.playing, "Намір і викладена карта мовчать до обміну")
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.shield_bash.playing)
		and not audio.double_bite.playing and battle.turn_history.is_empty(), "Розгін тарана починається першим")
	check(await wait_until(func() -> bool: return audio.double_bite.playing)
		and battle.turn_history.is_empty()
		and is_equal_approx(audio.shield_bash.volume_db, audio.shield_bash_volume_db),
		"Укус і таран звучать одночасно на штатних рівнях")
	check(await wait_until(func() -> bool: return audio.shield_block.playing)
		and battle.turn_history.back().hero_hp_lost == 0 and not audio.hero_hurt.playing,
		"Повний блок зберігає звук укусу й щита та виключає реакцію на ушкодження")
	check(battle.turn_history.back().card_effects[0].status_applied,
		"Таран озвучено при успішному порушенні стійки крізь ворожий блок")
	shell.open_pause()
	check(audio.double_bite.stream_paused and audio.shield_bash.stream_paused, "Пауза зупиняє обидва ефекти зближення")
	shell.resume_run()
	check(audio.double_bite.playing and audio.shield_bash.playing, "Після паузи обидва ефекти продовжуються")
	await keep_tail(audio.double_bite)

func verify_hero_hurt(periodic_only: bool) -> void:
	var screen := await ready_to_exchange(GUARD, 0)
	var audio := screen.run_audio
	var battle := screen.run.battle
	if periodic_only:
		screen.run.hero.block = 30
		battle.create_statuses()
		battle.statuses.apply(Statuses.FLESH_ROT, "test")
		battle.statuses.begin_exchange()
	else:
		screen.run.hero.block = 1
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return not battle.turn_history.is_empty()), "Герой зазнав обміну")
	var result: DungeonBattle.TurnResult = battle.turn_history.back()
	check(result.hero_hp_lost > 0 and audio.shield_block.playing, "Блок зі зменшенням HP · %s" % periodic_only)
	check((result.periodic_hero_hp == result.hero_hp_lost) == periodic_only
		and audio.hero_hurt.playing != periodic_only, "Реакція героя лише за пряму шкоду · %s" % periodic_only)
	await keep_tail(audio.hero_hurt)

func verify_acolyte_curse(lethal: bool) -> void:
	var screen := await ready_to_exchange(ACOLYTE, 4)
	var run := screen.run
	var battle := run.battle
	var audio := screen.run_audio
	if lethal:
		run.hero.hp = 1
	else:
		run.hero.block = battle.incoming_damage()
	check(not audio.acolyte_curse.playing, "Оголошений Проклятий обіт не запускає репліку")
	screen._on_action("end", null, run.revision)
	if not await wait_until(func() -> bool: return not battle.turn_history.is_empty()):
		check(false, "Завершився обмін із Послушником")
		return
	var result: DungeonBattle.TurnResult = battle.turn_history.back()
	var curse_applied := battle.statuses.next_count(Statuses.MUSCLE_DECAY) > 0
	if lethal:
		check(run.phase == Phase.LOST and not curse_applied, "Летальний удар не накладає статус")
		check(not audio.acolyte_curse.playing and audio.hero_hurt.playing,
			"При летальному ударі чути ушкодження без репліки обіту")
		check(await wait_until(func() -> bool: return audio.defeat.playing)
			and not audio.acolyte_curse.playing, "Сигнал поразки звучить без репліки обіту")
	else:
		check(result.hero_block_used > 0 and result.hero_hp_lost == 0 and curse_applied,
			"Проклятий обіт накладає статус крізь повний блок")
		check(audio.shield_block.playing and audio.acolyte_curse.playing,
			"При повному блоці чути щит і репліку застосованого обіту")
		await keep_tail(audio.acolyte_curse)

func verify_acolyte_victory() -> void:
	var screen := await ready_to_exchange(ACOLYTE, 4)
	var run := screen.run
	var audio := screen.run_audio
	var popup: Control = screen.hud.decision_popup
	run.battle.hp = 6
	run.battle.prepared.assign(["vow", "forbidden_technique"])
	run.hero.block = 1
	run.rules = run.rules.duplicate(true)
	run.rules.rewards = ["rest"]
	run.route[run.room + 1] = {"kind": "battle", "id": HOUND}
	screen._on_action("end", null, run.revision)
	check(await wait_until(func() -> bool: return audio.acolyte_curse.playing)
		and run.phase == Phase.REWARD and not audio.battle_victory.playing and not popup.visible,
		"Переможний обмін залишає місце репліці накладеного обіту")
	shell.open_pause()
	await get_tree().create_timer(0.10).timeout
	check(audio.acolyte_curse.stream_paused and not audio.battle_victory.playing and not popup.visible,
		"Під час паузи фанфара й нагорода чекають репліку")
	shell.resume_run()
	check(await wait_until(func() -> bool: return audio.battle_victory.playing)
		and not audio.acolyte_curse.playing and run.phase == Phase.REWARD,
		"Фанфара звучить після завершення репліки")
	check(await wait_until(func() -> bool: return popup.visible), "Нагорода доступна після старту фанфари")
	popup.rewards.choose_reward("rest", run.revision)
	check(await wait_until(func() -> bool: return popup.reward_result.visible), "Відкрито картку нагороди Послушника")
	popup.reward_ok.pressed.emit()
	check(screen.enemy_intro.visible and screen.enemy_intro.enemy_id == HOUND and screen.enemy_intro.sound.playing
		and not audio.acolyte_curse.playing and not audio.battle_victory.playing,
		"Швидке підтвердження не переносить репліку чи фанфару на наступного ворога")

func verify_cards(has_preparation: bool, slot := 3, stop_during_delay := false) -> void:
	var screen := await ready_to_exchange(PRIEST, slot)
	var battle := screen.run.battle
	var audio := screen.run_audio
	battle.prepared.assign(["vow", "lab_interrupting_strike"])
	battle.block = 30
	if has_preparation:
		battle.create_preparation()
		battle.preparation.create({"damage": 3}, battle.round_number)
	check(not audio.vow.playing and not audio.preparation_interrupt.playing, "Бонус і зрив чекають контакту")
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.vow.playing), "Обітниця звучить під час розіграшу бонусу")
	var result: DungeonBattle.TurnResult = battle.turn_history.back()
	check(result.card_effects[1].disrupted == has_preparation and result.attacks[0].hp_lost == 0
		and audio.preparation_interrupt.playing == has_preparation, "Звук зриву крізь блок лише за наявної підготовки")
	var delay: Timer = audio.priest_ritual_delay
	if slot != 3:
		check(delay.is_stopped() and not audio.priest_ritual.playing,
			"Зрив підготовки без нового Темного ритуалу не додає звуку ритуалу")
	elif not has_preparation:
		check(delay.is_stopped() and audio.priest_ritual.playing, "Ритуал без зриву звучить на контакті")
	else:
		check(not delay.is_stopped() and not audio.priest_ritual.playing,
			"При зриві новий ритуал чекає завершення акценту")
		if stop_during_delay:
			screen.stop_audio()
			await get_tree().create_timer(delay.wait_time + 0.05).timeout
			check(delay.is_stopped() and not audio.priest_ritual.playing,
				"Закриття аудіо скасовує відкладений ритуал")
			return
		shell.open_pause()
		var remaining := delay.time_left
		await get_tree().create_timer(0.15).timeout
		check(is_equal_approx(remaining, delay.time_left) and not audio.priest_ritual.playing,
			"Пауза зберігає інтервал перед ритуалом")
		shell.resume_run()
		check(await wait_until(func() -> bool: return audio.priest_ritual.playing),
			"Новий ритуал звучить після зриву")
	await keep_tail(audio.vow)

func verify_battle_victory(blind_reward: bool) -> void:
	var screen := await ready_to_exchange(GUARD, 0)
	var audio := screen.run_audio
	var run := screen.run
	var popup: Control = screen.hud.decision_popup
	var victory_volume: float = audio.battle_victory.volume_linear
	run.battle.hp = 1
	run.battle.prepared.assign(["strike"])
	run.rules = run.rules.duplicate(true)
	run.rules.rewards = ["rest"]
	if not blind_reward:
		run.rules.erase("reward_positions")
	run.route[run.room + 1] = {"kind": "battle", "id": HOUND}
	screen._on_action("end", null, run.revision)
	check(await wait_until(func() -> bool: return audio.battle_victory.playing)
		and run.phase == Phase.REWARD and not popup.visible and not audio.victory.playing,
		"Сигнал звичайної перемоги починається до показу нагород")
	check(await wait_until(func() -> bool: return popup.visible) and audio.battle_victory.playing
		and audio.battle_victory.get_playback_position() > 0.5,
		"Показ нагород продовжує сигнал перемоги з поточної позиції")
	popup.rewards.choose_reward("rest", run.revision)
	if blind_reward:
		var fades := func() -> bool:
			return audio.battle_victory.playing and audio.battle_victory.volume_linear < victory_volume
		check(await wait_until(fades), "Переворот нагороди приглушує сигнал перемоги")
		check(await wait_until(func() -> bool: return popup.reward_result.visible), "Після перевороту можна підтвердити нагороду")
		popup.reward_ok.pressed.emit()
	check(screen.enemy_intro.visible and screen.enemy_intro.enemy_id == HOUND and screen.enemy_intro.sound.playing
		and not audio.battle_victory.playing and is_equal_approx(audio.battle_victory.volume_linear, victory_volume),
		"Наступний ворог з’являється і звучить одразу після прийняття нагороди · сліпа=%s" % blind_reward)
	screen.refresh()
	check(not audio.battle_victory.playing, "Повторне оновлення екрана не запускає сигнал попередньої перемоги")

func verify_diary(choice: String, forced: bool) -> void:
	var screen: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
	var run := screen.run
	var audio := screen.run_audio
	run.route[run.room + 1] = {"kind": "event", "id": "forgotten_diary", "risky": forced}
	run.route[run.room + 2] = {"kind": "event", "id": "oath_hall", "risky": false}
	run.next_room()
	shell.install_battle(screen)
	check(audio.diary_appear.playing and not audio.diary_read.playing, "Звучить тільки поява щоденника · %s" % forced)
	if capture != null:
		await get_tree().create_timer(0.8).timeout
	audio.diary_appear.stop()
	screen.refresh()
	check(not audio.diary_appear.playing, "Оновлення попапу не повторює появу щоденника")
	var action := "confirm_event" if forced else "event"
	screen._on_action(action, choice, run.revision - 1)
	check(run.phase == Phase.EVENT and not audio.diary_read.playing, "Застаріла дія не озвучує читання")
	if forced:
		run.rules = run.rules.duplicate(true)
		run.rules.rewards.clear()
	screen._on_action(action, choice, run.revision)
	check(not audio.diary_appear.playing and not audio.battle_victory.playing
		and audio.diary_read.playing == (choice == "read") and not audio.blight_gain.playing,
		"Застосоване читання спочатку озвучує сторінку · %s · %s" % [choice, forced])
	if choice == "read":
		screen.refresh()
		check(not audio.blight_gain.playing, "Повторний рендер не випереджає перегортання")
		check(await wait_until(func() -> bool: return audio.blight_gain.playing) and not audio.diary_read.playing,
			"Скверна звучить після перегортання сторінки · %s" % forced)
		await keep_tail(audio.blight_gain)
	audio.blight_gain.stop()
	screen.refresh()
	check(not audio.diary_read.playing and not audio.blight_gain.playing,
		"Повторний рендер не відтворює сторінку чи Скверну")

func verify_stream(choice: String, wounded: bool, forced := false, stop_during_delay := false) -> void:
	var screen: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
	var run := screen.run
	var audio := screen.run_audio
	var delay: Timer = audio.heal_blight_delay
	run.route[run.room + 1] = {"kind": "event", "id": "dim_stream", "risky": forced}
	run.route[run.room + 2] = {"kind": "event", "id": "oath_hall", "risky": false}
	if wounded:
		run.hero.hp -= 8
	var hp_before := run.hero.hp
	var blight_before := run.corruption_added_outside_battle
	run.next_room()
	shell.install_battle(screen)
	var action := "confirm_event" if forced else "event"
	screen._on_action(action, choice, run.revision - 1)
	check(not audio.heal.playing and not audio.blight_gain.playing and delay.is_stopped(),
		"Застаріле рішення біля струмка не звучить")
	screen._on_action(action, choice, run.revision)
	if choice == "detour":
		check(run.hero.hp == hp_before and run.corruption_added_outside_battle == blight_before
			and not audio.heal.playing and not audio.blight_gain.playing and delay.is_stopped(),
			"Обхід струмка не додає лікування чи Скверни")
	elif not wounded:
		check(run.hero.hp == hp_before and run.corruption_added_outside_battle == blight_before + 1
			and not audio.heal.playing and audio.blight_gain.playing and delay.is_stopped(),
			"Примусове пиття з повним HP озвучує Скверну одразу")
	else:
		check(run.hero.hp == hp_before + 5 and run.corruption_added_outside_battle == blight_before + 1
			and audio.heal.playing and not audio.blight_gain.playing and not delay.is_stopped(),
			"Пиття спочатку озвучує фактичне лікування")
		if stop_during_delay:
			screen.stop_audio()
			await get_tree().create_timer(delay.wait_time + 0.05).timeout
			check(delay.is_stopped() and not audio.blight_gain.playing, "Вихід скасовує відкладену Скверну")
			return
		shell.open_pause()
		var remaining := delay.time_left
		await get_tree().create_timer(0.15).timeout
		check(audio.heal.stream_paused and is_equal_approx(remaining, delay.time_left)
			and not audio.blight_gain.playing, "Пауза зберігає інтервал від лікування до Скверни")
		shell.resume_run()
		check(await wait_until(func() -> bool: return audio.blight_gain.playing),
			"Після відновлення звучить Скверна")
	await keep_tail(audio.blight_gain)
