extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const RunView := preload("res://game/RunScreen.tscn")
const Wave := preload("res://game/ui/RotWaveEffects.gd")
const WHISPER := "enemy_catacomb_whisper"
const WAIT_MS := 7000

var shell: Node
var screen: RunScreen
var captures := ""
var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		captures = args[0]
		DirAccess.make_dir_recursive_absolute(captures)
	var locale := TranslationServer.get_locale()
	if args.size() > 1 and args[1] in Localization.LOCALES:
		Localization.apply_locale(args[1])
	shell = Shell.instantiate()
	add_child(shell)
	await get_tree().process_frame
	await verify_wave("partial", 1, true, Wave.Outcome.PARTIAL_BLOCK, 5, 4, 1)
	await verify_wave("full", 2, true, Wave.Outcome.FULL_BLOCK, 9, 0, 0)
	await verify_wave("direct", 0, false, Wave.Outcome.DIRECT_HIT, 0, 9, 2)
	await verify_other_intent()
	Localization.apply_locale(locale)
	shell.menu_music.stop()
	shell.menu_click.stop()
	shell.queue_free()
	await get_tree().create_timer(0.10).timeout
	print("Хвиля гниття · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_wave(label: String, guards: int, protected: bool, expected: Wave.Outcome,
		blocked: int, hp_lost: int, blight: int) -> void:
	if not open_fight(3, guards, protected):
		return
	var hud = screen.hud
	var wave: Wave = hud.rot_wave_effects
	var run := screen.run
	var blight_before := run.cards.count("corruption")
	check(hud.intent_art_id(run.battle) == Wave.WAVE and not wave.visible, "Хвиля чекає зіткнення · " + label)
	hud.battle_actions.end_turn_button.pressed.emit()
	if check(await wait_for(func(): return wave.stage == Wave.Stage.APPROACH), "Мла збирається · " + label):
		if not captures.is_empty():
			await get_tree().create_timer(0.23).timeout
			await capture(label + "-approach")
	if check(await wait_for(func(): return wave.stage == Wave.Stage.CONTACT), "Мла досягає героя · " + label):
		var result: DungeonBattle.TurnResult = hud.journal.active_summary
		check(wave.outcome == expected and wave.block_used == blocked and wave.direct_hp_lost == hp_lost
			and result.hero_block_used == blocked and result.hero_hp_lost == hp_lost,
			"Рух мли відповідає фактичному блоку й рані · " + label)
		check(wave.blight_gained == blight and result.enemy_action_corruption_gained == blight
			and run.cards.count("corruption") - blight_before == blight,
			"Лічильник реагує на фактично додану Скверну · " + label)
		if label == "partial":
			await verify_pause(wave)
		if not captures.is_empty():
			await get_tree().create_timer(0.14).timeout
			await capture(label + "-impact")
			await get_tree().create_timer(0.18).timeout
			await capture(label + "-fade")
	check(await wait_for(func(): return not screen.resolving) and not wave.visible and wave.blight_gained == 0,
		"Хвиля згасає до завершення штатного скиду · " + label)
	shell.return_to_menu()

func verify_pause(wave: Wave) -> void:
	shell.open_pause()
	var elapsed := wave.elapsed
	var progress: float = wave.fog.get_shader_parameter("progress")
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused and wave.elapsed == elapsed and wave.fog.get_shader_parameter("progress") == progress,
		"Пауза зупиняє рух мли")
	shell.resume_run()
	check(await wait_for(func(): return wave.elapsed > elapsed), "Рух мли продовжується після паузи")

func verify_other_intent() -> void:
	if not open_fight(2, 1, true):
		return
	var hud = screen.hud
	var wave: Wave = hud.rot_wave_effects
	check(hud.intent_art_id(screen.run.battle) != Wave.WAVE, "Вибрано Примарний удар")
	hud.battle_actions.end_turn_button.pressed.emit()
	await hud.arena.contact
	check(not wave.visible and wave.stage == Wave.Stage.IDLE, "Інший намір Шепоту не запускає млу")
	check(await wait_for(func(): return not screen.resolving), "Звичайний обмін завершився")
	shell.return_to_menu()

func open_fight(face: int, guards: int, protected: bool) -> bool:
	screen = RunView.instantiate()
	shell.add_child(screen)
	var run := screen.run
	if not check(run.start(19, "hardcore"), "Запустився звичайний забіг"):
		return false
	shell.install_battle(screen)
	screen.enemy_intro.continue_button.pressed.emit()
	screen.get_node("Board").cancel_roll()
	run.encounter(WHISPER)
	run.face = face
	run.finish_roll(run.roll_id)
	if run.phase == DungeonRun.Phase.MULLIGAN:
		run.command("keep", [], run.revision)
	run.battle.ignore_corruption = protected
	run.battle.deck.hand.assign(["defend", "defend", "strike"])
	screen.refresh()
	for index in guards:
		screen.hud.hand.get_child(0).pressed.emit()
	return true

func wait_for(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + WAIT_MS
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return predicate.call()

func capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	check(frame.save_png(captures.path_join(label + ".png")) == OK, "Збережено кадр · " + label)

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
	return ok
