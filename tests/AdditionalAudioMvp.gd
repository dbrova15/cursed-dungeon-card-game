extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Phase := DungeonRun.Phase
const Statuses := preload("res://game/battle/BattleStatuses.gd")
const ContactCapture := preload("res://tests/ContactAudioCapture.gd")
const ACOLYTE := "enemy_fallen_acolyte"
const SLAVE := "enemy_forgotten_slave"
const WHISPER := "enemy_catacomb_whisper"
const PRIEST := "enemy_bone_priest"
const GUARD := "enemy_rotting_guard"
const APPEARANCE := {
	ACOLYTE: "fallen_acolyte_prayer.wav",
	SLAVE: "forgotten_slave_chain_drag.wav",
	WHISPER: "catacomb_whisper_presence.wav",
	PRIEST: "bone_priest_spawn.wav",
}

var shell: Node
var checks := 0
var failures := 0
var capture: AudioEffectCapture
var recording := PackedByteArray()
var mix_peak := 0.0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		capture = AudioEffectCapture.new()
		capture.buffer_length = 1.0
		AudioServer.add_bus_effect(0, capture)
	shell = Shell.instantiate()
	add_child(shell)
	await verify_scenarios()
	shell.queue_free()
	await get_tree().create_timer(0.20).timeout
	if capture != null:
		save_recording(args[0])
	print("Нові звуки · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_scenarios() -> void:
	await verify_appearances()
	await verify_attacks()
	await verify_sword_and_shield(false)
	await verify_sword_and_shield(true)
	for ignored in [true, false]:
		for card_adds_corruption in [false, true]:
			await verify_whisper(ignored, card_adds_corruption)
	await verify_priest(false)
	await verify_priest(true)
	await verify_choices()
	await verify_bitter_potion(true)
	await verify_bitter_potion(false)
	await verify_endings()

func open_encounter(enemy_id: String, slot: int) -> RunScreen:
	var screen: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
	screen.run.encounter(enemy_id)
	screen.run.face = slot + 1
	shell.install_battle(screen)
	return screen

func verify_appearances() -> void:
	for enemy_id: String in APPEARANCE:
		var screen := open_encounter(enemy_id, 0)
		var popup := screen.enemy_intro
		var sound: AudioStreamPlayer = popup.sound
		check(popup.visible and sound.playing and sound.bus == &"SFX"
			and sound.stream.resource_path.ends_with(APPEARANCE[enemy_id]), "Поява · " + enemy_id)
		check_pcm(sound.stream)
		if enemy_id == ACOLYTE:
			var audio := screen.run_audio
			for cue: AudioStreamPlayer in [audio.chain_lunge, audio.acolyte_curse, audio.whisper_attack,
					audio.priest_ritual, audio.priest_seal, audio.heal, audio.cleanse, audio.victory, audio.defeat]:
				check_pcm(cue.stream)
		if capture != null:
			await keep_tail(sound)
		sound.stop()
		screen.refresh()
		check(not sound.playing, "Повторний показ не запускає звук · " + enemy_id)

func check_pcm(stream: AudioStream) -> void:
	var wav := stream as AudioStreamWAV
	check(wav != null and wav.format == AudioStreamWAV.FORMAT_16_BITS and wav.mix_rate == 48000
		and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "PCM16, 48 кГц, без циклу · " + stream.resource_path.get_file())

func ready_to_exchange(enemy_id: String, slot: int) -> RunScreen:
	var screen := open_encounter(enemy_id, slot)
	screen.enemy_intro.continue_button.pressed.emit()
	check(await wait_until(func() -> bool: return screen.run.phase == Phase.MULLIGAN and not screen.resolving),
		"Кидок і рука · " + enemy_id)
	await screen.replace_hand([], screen.run.revision)
	return screen

func verify_attacks() -> void:
	var screen := await ready_to_exchange(SLAVE, 0)
	var audio := screen.run_audio
	screen.run.hero.block = 30
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.chain_lunge.playing)
		and not audio.shield_block.playing, "Кайдани звучать до контакту")
	check(await wait_until(func() -> bool: return audio.shield_block.playing),
		"Щит приймає удар кайданів")
	await keep_tail(audio.shield_block)

	screen = await ready_to_exchange(ACOLYTE, 4)
	audio = screen.run_audio
	check(not audio.acolyte_curse.playing, "Оголошений обіт мовчить до виконання")
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.acolyte_curse.playing), "Проклятий обіт")
	await keep_tail(audio.acolyte_curse)

func verify_sword_and_shield(enemy_blocks: bool) -> void:
	var screen := await ready_to_exchange(GUARD, 0)
	var battle := screen.run.battle
	var audio := screen.run_audio
	battle.prepared.assign(["strike"])
	battle.block = 30 if enemy_blocks else 0
	screen.run.hero.block = 30
	var delay: Timer = audio.sword_hit_delay
	var probe: ContactCapture
	var timeout_seen: Array[bool] = []
	if not enemy_blocks:
		probe = ContactCapture.new(audio.shield_block, audio.sword_hit)
		delay.timeout.connect(func() -> void: timeout_seen.append(true), CONNECT_ONE_SHOT)
	screen._on_action("end", null, screen.run.revision)
	if not await wait_until(func() -> bool: return not battle.turn_history.is_empty()):
		if probe != null:
			probe.close()
		check(false, "Завершився обмін мечем і щитом")
		return
	var result: DungeonBattle.TurnResult = battle.turn_history.back()
	check(result.hero_block_used > 0 and result.hero_hp_lost == 0
		and (result.attacks[0].hp_lost == 0) == enemy_blocks, "Обидва бойові контакти виконані")
	check(audio.shield_block.playing and not audio.sword_hit.playing and delay.is_stopped() == enemy_blocks,
		"Щит звучить на контакті, відкладено лише фактичне влучання · блок ворога=%s" % enemy_blocks)
	if not enemy_blocks:
		await verify_recorded_contact(probe, delay, func() -> bool: return not timeout_seen.is_empty())
		audio.play_exchange(result, screen.hud.intent_art_id(battle), GUARD)
		shell.open_pause()
		var remaining := delay.time_left
		await get_tree().create_timer(delay.wait_time + 0.04).timeout
		check(not audio.sword_hit.playing and is_equal_approx(delay.time_left, remaining),
			"Пауза зберігає затримку влучання")
		shell.resume_run()
		check(await wait_until(func() -> bool: return audio.sword_hit.playing),
			"Влучання звучить після відновлення обміну")
	await keep_tail(audio.shield_block)
	if not enemy_blocks:
		audio.play_exchange(result, screen.hud.intent_art_id(battle), GUARD)
		check(not delay.is_stopped(), "Окреме влучання очікує запуску")
		screen.stop_audio()
		await get_tree().create_timer(delay.wait_time + 0.04).timeout
		check(delay.is_stopped() and not audio.sword_hit.playing, "Закриття аудіо забігу скасовує відкладене влучання")

func verify_recorded_contact(probe: ContactCapture, delay: Timer, has_timed_out: Callable) -> void:
	const FRAME_TOLERANCE := 0.04
	var contact_ready := func() -> bool: return probe.sword.playing or has_timed_out.call()
	check(await wait_until(contact_ready) and has_timed_out.call() and delay.is_stopped() and probe.sword.playing,
		"Одноразовий таймер запускає влучання своїм сигналом завершення")
	if await wait_until(probe.read_onsets):
		var gap := probe.onset_gap()
		# Різні драйвери приймають команду у блоках різної довжини.
		var mix_block := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
		check(probe.capture.get_discarded_frames() == 0 and gap > 0.0
			and absf(gap - delay.wait_time) <= mix_block + FRAME_TOLERANCE,
			"PCM-акцент щита передує мечу в межах буфера драйвера")
		print("Щит і меч · між початками PCM %.0f мс · буфер %.0f мс" % [gap * 1000.0, mix_block * 1000.0])
	else:
		check(false, "У записі мікшера є обидва акценти")
	probe.close()

func verify_whisper(ignored: bool, card_adds_corruption: bool) -> void:
	var screen := await ready_to_exchange(WHISPER, 0)
	var battle := screen.run.battle
	var audio := screen.run_audio
	battle.ignore_corruption = ignored
	if card_adds_corruption:
		battle.prepared.assign(["forbidden_technique"])
	screen.run.hero.block = 30
	screen._on_action("end", null, screen.run.revision)
	if not await wait_until(func() -> bool: return not battle.turn_history.is_empty()):
		check(false, "Завершився обмін із Катакомбним Шепотом")
		return
	var result: DungeonBattle.TurnResult = battle.turn_history.back()
	var sources := " · Скверну ворога відвернуто=%s, карта героя=%s" % [ignored, card_adds_corruption]
	check(result.corruption_gained == int(card_adds_corruption) + int(not ignored)
		and result.corruption_ignored == ignored, "Очікуваний приріст Скверни" + sources)
	check(audio.whisper_attack.playing == (not ignored) and audio.blight_gain.playing == (ignored and card_adds_corruption),
		"Голос і загальний звук відповідають джерелу Скверни" + sources)
	if not ignored:
		check(await wait_until(func() -> bool: return audio.blight_gain.playing),
			"Акцент Скверни звучить після шепоту" + sources)
	await keep_tail(audio.blight_gain)

func verify_priest(periodic: bool) -> void:
	var screen := await ready_to_exchange(PRIEST, 3)
	var battle := screen.run.battle
	var audio := screen.run_audio
	battle.hp = 1
	if periodic:
		battle.create_statuses()
		battle.statuses.apply(Statuses.LACERATION, "test")
		battle.statuses.begin_exchange()
	else:
		battle.prepared.assign(["strike"])
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return audio.priest_seal.playing) and not battle.seal,
		"Злам печаті · " + ("періодична шкода" if periodic else "прямий удар"))
	check(audio.priest_ritual.playing, "Фактичне створення Темного ритуалу")
	check((battle.turn_history.back().periodic_enemy_hp > 0) == periodic, "Джерело шкоди відповідає сценарію")
	await keep_tail(audio.priest_ritual)

func offer_reward(screen: RunScreen, id: String) -> void:
	var run := screen.run
	run.route[run.room + 1] = {"kind": "event", "id": "oath_hall", "risky": false}
	run.phase = Phase.REWARD
	run.reward_source = "battle"
	run.reward_ids.assign([id])
	screen.refresh()

func verify_choices() -> void:
	var screen: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
	offer_reward(screen, "rest")
	shell.install_battle(screen)
	var run := screen.run
	var audio := screen.run_audio
	screen._on_action("reward", "rest", run.revision)
	check(not audio.heal.playing, "Лікування при повному HP мовчить")
	offer_reward(screen, "rest")
	run.hero.hp -= 6
	screen._on_action("reward", "rest", run.revision - 1)
	check(not audio.heal.playing, "Застаріла команда не озвучується")
	screen._on_action("reward", "rest", run.revision)
	check(audio.heal.playing and run.hero.hp == run.hero.hp_max - 1, "Фактичне лікування")
	await keep_tail(audio.heal)
	offer_reward(screen, "purification_scroll")
	screen._on_action("reward", "purification_scroll", run.revision)
	check(not audio.cleanse.playing, "Немає карт Скверни для очищення")
	run.add_corruption(2)
	screen.refresh()
	offer_reward(screen, "forbidden_ritual")
	screen._on_action("reward", "forbidden_ritual", run.revision)
	check(audio.cleanse.playing and run.cards.count("corruption") == 0,
		"Очищення двох карт за одне рішення")
	if capture == null:
		audio.cleanse.stop()
	else:
		await keep_tail(audio.cleanse)
	screen.refresh()
	check(not audio.cleanse.playing, "Очищення не повторюється при рендері")

func verify_bitter_potion(wounded: bool) -> void:
	var screen: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
	var run := screen.run
	if wounded:
		run.hero.hp -= 12
	var hp_before := run.hero.hp
	var corruption_before := run.corruption_added_outside_battle
	offer_reward(screen, "bitter_potion")
	shell.install_battle(screen)
	var popup: Control = screen.hud.decision_popup
	var audio := screen.run_audio
	popup.rewards.choose_reward("bitter_potion", run.revision)
	check(await wait_until(func() -> bool: return popup.reward_ok.is_visible_in_tree())
		and not audio.heal.playing and not audio.blight_gain.playing,
		"Переворот зілля ще не застосовує лікування чи Скверну")
	popup.reward_ok.pressed.emit()
	check(run.hero.hp == hp_before + (10 if wounded else 0)
		and run.corruption_added_outside_battle == corruption_before + 1
		and audio.heal.playing == wounded and audio.blight_gain.playing != wounded,
		"Після зілля лікування має пріоритет лише за фактичного відновлення HP")
	if wounded:
		screen.refresh()
		check(not audio.blight_gain.playing, "Оновлення не випереджає відкладену Скверну")
		check(await wait_until(func() -> bool: return audio.blight_gain.playing), "Скверна після акценту лікування")
	await keep_tail(audio.blight_gain)
	audio.blight_gain.stop()
	screen.refresh()
	check(not audio.blight_gain.playing, "Наслідок зілля не повторюється")

func verify_endings() -> void:
	for won in [false, true]:
		var screen := await ready_to_exchange(PRIEST if won else GUARD, 3 if won else 0)
		var audio := screen.run_audio
		var battle := screen.run.battle
		if won:
			battle.seal = false
			battle.hp = 1
			battle.prepared.assign(["strike"])
		else:
			screen.run.hero.hp = 1
		screen._on_action("end", null, screen.run.revision)
		if won:
			if not await wait_until(func() -> bool: return not battle.turn_history.is_empty()):
				check(false, "Останній обмін Жерця завершився")
				continue
			var result: DungeonBattle.TurnResult = battle.turn_history.back()
			var preparations := result.preparation_events.map(func(event: Dictionary) -> String: return event.kind)
			check("created" in preparations and "unused" in preparations and not result.continues
				and audio.priest_ritual_delay.is_stopped()
				and not audio.priest_ritual.playing and not audio.victory.playing,
				"Ритуал у летальному обміні не запускається до показу перемоги")
			# Відтворюємо хвіст попереднього ритуалу окремо від скасованої підготовки.
			audio.priest_ritual.play()
			check(audio.priest_ritual.playing, "Змодельовано хвіст попереднього Темного ритуалу")
		var ending: AudioStreamPlayer = audio.victory if won else audio.defeat
		check(await wait_until(func() -> bool: return ending.playing)
			and screen.run.phase == (Phase.WON if won else Phase.LOST)
			and not audio.battle_victory.playing, "Початок фіналу без сигналу звичайної перемоги")
		if won:
			check(not audio.priest_ritual.playing, "На початку фанфари хвіст ритуалу вже зупинено")
			check(audio.ambience.volume_db < audio.ambience_volume_db, "При перемозі фон приглушено")
		else:
			check(audio.ambience.playing and is_equal_approx(audio.ambience.volume_db, audio.ambience_volume_db)
				and ending.volume_db >= 4.0, "При поразці фон триває на штатному рівні, серце підсилено")
		shell.open_pause()
		check(ending.stream_paused, "Фінал призупинено")
		shell.resume_run()
		var ambience_restored := func() -> bool:
			return not ending.playing and is_equal_approx(audio.ambience.volume_db, audio.ambience_volume_db)
		check(await wait_until(ambience_restored), "Фон відновився · " + ("перемога" if won else "поразка"))
		screen.refresh()
		check(not ending.playing, "Фінал одноразовий")

func keep_tail(sound: AudioStreamPlayer) -> void:
	if capture != null and sound.playing:
		await wait_until(func() -> bool: return not sound.playing)

func _process(_delta: float) -> void:
	if capture == null:
		return
	var frames := capture.get_buffer(capture.get_frames_available())
	var offset := recording.size()
	recording.resize(offset + frames.size() * 4)
	for frame in frames:
		mix_peak = maxf(mix_peak, maxf(absf(frame.x), absf(frame.y)))
		recording.encode_s16(offset, roundi(clampf(frame.x, -1.0, 1.0) * 32767.0))
		recording.encode_s16(offset + 2, roundi(clampf(frame.y, -1.0, 1.0) * 32767.0))
		offset += 4

func save_recording(path: String) -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(AudioServer.get_mix_rate())
	wav.stereo = true
	wav.data = recording
	check(mix_peak > 0.01 and mix_peak < 1.0 and capture.get_discarded_frames() == 0,
		"Стереомікс без перевантаження та пропущених кадрів")
	check(wav.save_to_wav(path) == OK, "Збережено ігровий стереомікс")
	print("Master · %.2f dBFS · %.2f с" % [linear_to_db(mix_peak), wav.get_length()])

func wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 8000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return condition.call()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
