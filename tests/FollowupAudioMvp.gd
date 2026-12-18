extends "res://tests/AdditionalAudioMvp.gd"

const HOUND := "enemy_bone_hound"

func verify_scenarios() -> void:
	await verify_bash_and_bite()
	await verify_hero_hurt(false)
	await verify_hero_hurt(true)
	await verify_cards(false)
	await verify_cards(true)
	await verify_battle_victory()
	await verify_diary("leave", false)
	await verify_diary("read", false)
	await verify_diary("read", true)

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
		and battle.turn_history.is_empty(), "Укус звучить під час підльоту, навіть разом із тараном")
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

func verify_cards(has_preparation: bool) -> void:
	var screen := await ready_to_exchange(PRIEST, 3)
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
	await keep_tail(audio.vow)

func verify_battle_victory() -> void:
	var screen := await ready_to_exchange(GUARD, 0)
	var audio := screen.run_audio
	screen.run.battle.hp = 1
	screen.run.battle.prepared.assign(["strike"])
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.battle_victory.playing)
		and screen.run.phase == Phase.REWARD and screen.hud.decision_popup.visible
		and not audio.victory.playing, "Звичайна перемога звучить при показі нагород")
	await keep_tail(audio.battle_victory)
	audio.battle_victory.stop()
	screen.refresh()
	check(not audio.battle_victory.playing, "Повторний показ нагород не повторює сигнал перемоги")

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
		and audio.diary_read.playing == (choice == "read"), "Лише застосоване читання перегортає сторінку · %s · %s" % [choice, forced])
	await keep_tail(audio.diary_read)
	audio.diary_read.stop()
	screen.refresh()
	check(not audio.diary_read.playing, "Повторний рендер не озвучує читання щоденника")
