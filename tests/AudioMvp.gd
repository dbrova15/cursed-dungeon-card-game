extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const Phase := DungeonRun.Phase

var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var shell := Shell.instantiate()
	add_child(shell)
	for bus in [&"Music", &"Ambience", &"SFX", &"UI"]:
		check(AudioServer.get_bus_index(bus) > 0, "Шина %s є в міксі" % bus)
	shell.menu.get_node("%OpenHelp").pressed.emit()
	check(shell.menu_click.playing, "Підтверджена кнопка меню відтворює клік")
	check(shell.prepare_battle("unavailable") == null, "Відхилений запуск не встановлює забіг")
	var screen: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
	check(screen != null, "Підготовлено забіг")
	if screen != null:
		screen.run.encounter("enemy_rotting_guard")
		screen.run.face = 5
		screen.refresh()
		check(not screen.run_audio.ambience.playing and not screen.enemy_intro.sound.playing,
			"Прихований забіг ще не звучить")
		shell.install_battle(screen)
		await verify_lifecycle(shell, screen)
		var board := screen.get_node("Board")
		check(board.active_token < 0 and not screen.hud.deck_motion.card_draw.playing,
			"До підтвердження ворога кубик і роздача чекають")
		screen.enemy_intro.continue_button.pressed.emit()
		check(board.active_token == screen.run.roll_id and not screen.enemy_intro.sound.playing,
			"Підтвердження зупиняє гарчання й запускає фізичний кидок")
		await verify_cards(screen)
		await verify_exchange(screen)
		verify_sword_intents(screen)
		await verify_contact(screen)
		await verify_rewards(screen)
		await verify_outcomes(screen)
		var previous: AudioStreamPlayer = screen.run_audio.ambience
		var replacement: RunScreen = shell.prepare_battle(CharacterCatalog.DEFAULT_ID)
		check(replacement != null, "Забіг для перезапуску підготовлено")
		if replacement != null:
			shell.install_battle(replacement)
			check(not previous.playing and replacement.run_audio.ambience.playing,
				"Після перезапуску звучить лише новий забіг")
			previous = replacement.run_audio.ambience
			shell.return_to_menu()
			check(not previous.playing and shell.menu.visible, "Повернення до меню зупиняє звук забігу")
	shell.queue_free()
	await get_tree().create_timer(0.10).timeout
	print("Аудіо · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_lifecycle(shell: Node, screen: RunScreen) -> void:
	var ambience: AudioStreamPlayer = screen.run_audio.ambience
	var music: AudioStreamPlayer = shell.menu_music
	check(music.bus == &"Music" and ambience.bus == &"Ambience" and shell.menu_click.bus == &"UI",
		"Музика, фон катакомб і кліки мають незалежні шини")
	var stream := ambience.stream as AudioStreamOggVorbis
	check(ambience.playing and stream != null and stream.loop and is_zero_approx(stream.loop_offset)
		and is_equal_approx(stream.get_length(), 44.75), "Цикл атмосфери запускається після показу")
	var growl: AudioStreamPlayer = screen.enemy_intro.sound
	check(growl.playing and growl.bus == &"SFX" and growl.stream.resource_path.ends_with("undead_warrior_growl.wav"),
		"Гнилий Сторож гарчить у попапі на шині SFX")
	growl.stop()
	screen.refresh()
	check(not growl.playing, "Оновлення бою не повторює гарчання")
	shell.open_pause()
	check(ambience.stream_paused and music.stream_paused and shell.menu_click.playing
		and shell.menu_click.can_process(), "Пауза заморожує атмосферу й дозволяє звук меню")
	var levels := Vector2(music.volume_linear, ambience.volume_linear)
	await get_tree().create_timer(0.15).timeout
	check(Vector2(music.volume_linear, ambience.volume_linear).is_equal_approx(levels),
		"На паузі рівні обох фонів завмирають")
	shell.resume_run()
	check(ambience.playing and not ambience.stream_paused and not music.stream_paused, "Плавний перехід продовжується")

func verify_cards(screen: RunScreen) -> void:
	var draw: AudioStreamPlayer = screen.hud.deck_motion.card_draw
	var flip: AudioStreamPlayer = screen.hud.deck_motion.card_flip
	check(await wait_until(func() -> bool: return draw.playing), "Рух добору запускає шелест")
	check(not flip.playing, "У польоті сорочкою догори звук перевороту ще не грає")
	check(flip.stream == screen.hud.decision_popup.reward_claim.stream and flip.stream != draw.stream,
		"Переворот використовує готовий звук нагороди, окремий від шелесту добору")
	check(await wait_until(func() -> bool: return flip.playing), "Після прильоту звучить переворот карти")
	if not await wait_until(func() -> bool: return screen.run.phase == Phase.MULLIGAN and not screen.resolving):
		check(false, "Роздача завершилася")
		return
	await screen.replace_hand([], screen.run.revision)
	var play_sound: AudioStreamPlayer = screen.hud.arena.card_play
	screen._on_action("card", -1, screen.run.revision)
	check(not play_sound.playing, "Відхилена підготовка не озвучується")
	for card: Button in screen.hud.hand.get_children():
		if not card.disabled:
			card.pressed.emit()
			break
	check(play_sound.playing, "Прийнята підготовка запускає звук польоту")
	var shuffle: AudioStreamPlayer = screen.hud.deck_motion.deck_shuffle
	var moving_cards: Array[Node] = screen.hud.hand.get_children()
	screen.hud.deck_motion.deal(moving_cards.slice(0, 2), 0)
	check(await wait_until(func() -> bool: return shuffle.playing), "Повернення скиду запускає тасування")
	if shuffle.playing:
		await shuffle.finished
	await get_tree().create_timer(screen.hud.deck_motion.deal_seconds + 0.15).timeout

func verify_exchange(screen: RunScreen) -> void:
	var audio: Node = screen.run_audio
	var swing: AudioStreamPlayer = screen.hud.arena.sword_swing
	check(screen.run.battle.intent_slot == 4, "Бойовий контакт перевіряється з наміром E Сторожа")
	screen._on_action("end", null, screen.run.revision)
	check(await wait_until(func() -> bool: return swing.playing), "Замах звучить під час зближення карт")
	check(not audio.sword_hit.playing and not audio.shield_block.playing, "Під час замаху контакт ще не звучить")
	check(await wait_until(func() -> bool: return audio.sword_hit.playing or audio.shield_block.playing),
		"Результат обміну запускає контактний звук")
	check(await wait_until(func() -> bool: return screen.run.phase == Phase.PLAY and not screen.resolving),
		"Обмін і наступна роздача завершилися")
	audio.sword_hit.stop()
	audio.shield_block.stop()

func verify_sword_intents(screen: RunScreen) -> void:
	var run := DungeonRun.new()
	if not run.start(0):
		check(false, "Запущено контрольний забіг F")
		return
	run.encounter("enemy_rotting_guard")
	var battle := run.battle
	var audio: Node = screen.run_audio
	battle.begin_turn(3)
	var stance: String = screen.hud.intent_art_id(battle)
	check(not audio.has_sword_swing(battle, stance), "Стійка D Сторожа без замаху")
	battle.prepared.assign(["lab_break_stance"])
	check(not audio.has_sword_swing(battle, stance), "Таранний удар щитом без звуку меча")
	battle.prepared.assign(["lab_piercing_strike"])
	check(audio.has_sword_swing(battle, stance), "Пробивний удар героя має звук замаху")
	battle.prepared.clear()
	battle.begin_turn(4)
	check(audio.has_sword_swing(battle, screen.hud.intent_art_id(battle)), "Подвійний удар E має звук замаху")

func verify_contact(screen: RunScreen) -> void:
	var audio: Node = screen.run_audio
	var art := "enemy_rotting_guard.intent.e"
	var turn := DungeonBattle.TurnResult.new()
	turn.attacks = [{"id": "lab_piercing_strike", "hp_lost": 4, "immune": false}]
	turn.hero_block_used = 2
	audio.play_exchange(turn, art)
	check(audio.shield_block.playing and not audio.sword_hit.playing, "При одночасному контакті щит звучить першим")
	check(await wait_until(func() -> bool: return audio.sword_hit.playing), "Влучання меча звучить після акценту щита")
	audio.shield_block.stop()
	audio.sword_hit.stop()
	turn.hero_block_used = 0
	audio.play_exchange(turn, art)
	check(audio.sword_hit.playing and not audio.shield_block.playing, "Шкода від меча озвучується")
	audio.sword_hit.stop()
	turn.attacks[0].merge({"hp_lost": 0, "immune": true}, true)
	turn.corruption_gained = 2
	turn.hero_hp_lost = 3
	turn.periodic_hero_hp = 3
	turn.periodic_enemy_hp = 3
	audio.play_exchange(turn, art)
	check(audio.blight_gain.playing and not audio.sword_hit.playing and not audio.shield_block.playing,
		"Скверна озвучується, імунна ціль і періодична шкода не дають звуку контакту")
	audio.blight_gain.stop()

func verify_rewards(screen: RunScreen) -> void:
	var run := screen.run
	# Ізолюємо підтвердження нагород від попапів наступних боїв.
	for offset in [1, 2]:
		run.route[run.room + offset] = {"kind": "event", "id": "oath_hall", "risky": false}
	var popup: Control = screen.hud.decision_popup
	run.reward_ids.assign(["purified_vow", "endurance_mark", "blade"])
	run.reward_source = "battle"
	run.phase = Phase.REWARD
	screen.refresh()
	var click: AudioStreamPlayer = screen.get_parent().menu_click
	click.stop()
	popup.rewards.get_child(0).get_child(0).pressed.emit()
	check(click.playing, "Динамічна кнопка нагороди використовує спільний клік")
	check(await wait_until(func() -> bool: return popup.reward_claim.playing), "Відкриття пропозиції озвучується")
	check(await wait_until(func() -> bool: return popup.reward_ok.is_visible_in_tree()), "Розкрилася кнопка підтвердження")
	popup.reward_claim.stop()
	click.stop()
	popup.reward_ok.pressed.emit()
	check(click.playing, "ОК у попапі використовує спільний клік")
	check(run.phase == Phase.TARGET and not popup.reward_claim.playing, "Підтвердження відкритої карти без дубля")
	screen._on_action("target", [0], run.revision)
	check(run.phase != Phase.TARGET and not popup.reward_claim.playing, "Вибір цілі після перевороту без дубля")
	run.reward_ids.assign(["blade"])
	run.reward_source = "battle"
	run.phase = Phase.REWARD
	screen.refresh()
	popup.rewards.get_child(0).get_child(0).pressed.emit()
	check(await wait_until(func() -> bool: return popup.reward_claim.playing), "Одинична сліпа нагорода має звук перевороту")
	check(await wait_until(func() -> bool: return popup.reward_ok.is_visible_in_tree()), "Одинична нагорода потребує підтвердження")
	popup.reward_claim.stop()
	popup.reward_ok.pressed.emit()
	check(run.phase != Phase.REWARD and not popup.reward_claim.playing, "Підтвердження одиничної нагороди без дубля")

func verify_outcomes(screen: RunScreen) -> void:
	var audio: Node = screen.run_audio
	var run := screen.run
	run.add_corruption(2)
	screen.refresh()
	check(audio.blight_gain.playing, "Додавання Скверни поза боєм озвучується")
	audio.blight_gain.stop()
	screen.refresh()
	check(not audio.blight_gain.playing, "Повторне оновлення не озвучує ту саму Скверну")
	run.route[run.room] = {"kind": "event", "id": "oath_hall", "risky": true}
	run.enter_event(Registry.get_event("oath_hall"), true)
	screen.refresh()
	check(not audio.blight_gain.playing, "Попап показує примусову подію до застосування Скверни")
	screen._on_action("confirm_event", null, run.revision)
	check(audio.blight_gain.playing, "Підтверджена примусова подія озвучує отриману Скверну")
	audio.blight_gain.stop()
	run.encounter("enemy_bone_hound")
	screen.refresh()
	var growl: AudioStreamPlayer = screen.enemy_intro.sound
	check(growl.playing and growl.stream.resource_path.ends_with("bone_hound_growl.wav"),
		"Зустріч із Кістяним Псом озвучується в попапі")
	screen.enemy_intro.continue_button.pressed.emit()
	if not await wait_until(func() -> bool: return run.phase == Phase.MULLIGAN and not screen.resolving):
		check(false, "Роздача після представлення Кістяного Пса завершилася")
		return
	run.command("keep", [], run.revision)
	screen.refresh()
	screen._on_action("escape", null, run.revision)
	check(not audio.blight_gain.playing, "Відкриття підтвердження втечі не озвучує Скверну")
	screen._on_action("flee", null, run.revision)
	check(audio.blight_gain.playing, "Підтверджена втеча озвучує Скверну")
	run.phase = Phase.WON
	screen.refresh()
	check(screen.hud.demo_ending.visible and audio.victory.playing
		and audio.ambience.volume_db < audio.ambience_volume_db, "Фанфара фіналу приглушує фон")
	var victory_finished := func() -> bool:
		return not audio.victory.playing and is_equal_approx(audio.ambience.volume_db, audio.ambience_volume_db)
	check(await wait_until(victory_finished), "Після фанфари рівень фону відновився")
	screen.refresh()
	check(not audio.victory.playing, "Оновлення фіналу не повторює фанфару")

func wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return condition.call()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
