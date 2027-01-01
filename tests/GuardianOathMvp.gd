extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const RunView := preload("res://game/RunScreen.tscn")
const OathEffects := preload("res://game/ui/GuardianOathEffects.gd")
const Phase := DungeonRun.Phase
const GUARD := "enemy_rotting_guard"
const CHARGE := "lab_decisive_charge"
const OATH_STRIKE := "oath_strike"
const WAIT_MS := 7000

var shell: Node
var screen: RunScreen
var checks := 0
var failures := 0
var captures := ""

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
	await verify_carry()
	await verify_pair([CHARGE, OATH_STRIKE], 0, 5, 24, [Vector2i(0, 1)], "charge-first")
	await verify_pair([OATH_STRIKE, CHARGE], 0, 0, 19, [], "oath-first")
	await verify_pair([OATH_STRIKE, CHARGE], 3, 5, 24, [Vector2i(-1, 0)], "block-held")
	await verify_pair(["defend", OATH_STRIKE], 0, 5, 11, [Vector2i(0, 1)], "guard-first")
	Localization.apply_locale(locale)
	shell.menu_music.stop()
	shell.menu_click.stop()
	shell.queue_free()
	await get_tree().create_timer(0.10).timeout
	print("Клятва Стійкості · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func verify_carry() -> void:
	shell.menu.get_node("%Tutorial").pressed.emit()
	screen = shell.battle
	if not check(screen != null and screen.run is TutorialRun, "Навчання запускається"):
		return
	var run := screen.run
	screen._on_action("move", "r_1_0", run.revision)
	screen._on_room_landed(run.roll_id)
	screen.room_reveal.result_continue.pressed.emit()
	await land()
	var hud = screen.hud
	var fx: OathEffects = hud.guardian_oath_effects
	if not check(run.phase == Phase.PLAY and not screen.battle_prompt.visible,
		"Після пояснень доступна стартова рука Сторожа"):
		return
	prepare("defend")
	prepare("defend")
	check(fx.stage == OathEffects.Stage.PREVIEW and fx.forecast_carry == 3 and fx.is_visible_in_tree(),
		"Два Захисти дають видимий прогноз перенесення трьох одиниць блоку")
	prepare("strike")
	check(fx.forecast_carry == 0 and not fx.visible, "Остання витрачена енергія гасить перенесення")
	hud.arena.staged.back().pressed.emit()
	check(fx.forecast_carry == 3 and fx.visible, "Після повернення атаки позначка відновлюється")
	await wait_for(func(): return hud.arena.arrivals.is_empty())
	await get_tree().create_timer(0.12).timeout
	await capture("carry-preview")
	hud.battle_actions.end_turn_button.pressed.emit()
	if check(await wait_for(func(): return fx.stage == OathEffects.Stage.CONTACT), "Перенесення видно після контакту"):
		var result: DungeonBattle.TurnResult = hud.journal.active_summary
		check(result.hero_block_used == 7 and result.hero_block_carried == 3 and run.hero.block == 3,
			"Ефект і лічильник відповідають фактичному блоку")
		shell.open_pause()
		var elapsed := fx.elapsed
		await get_tree().process_frame
		await get_tree().process_frame
		check(get_tree().paused and fx.elapsed == elapsed, "Пауза зупиняє відблиск перенесення")
		shell.resume_run()
		await get_tree().create_timer(0.20).timeout
		await capture("carry-contact")
	await idle()
	check(not fx.visible, "Після скиду відблиску немає під час кидка")
	dismiss_lessons()
	screen._on_landed(run.roll_id)
	if check(await wait_for(func(): return fx.stage == OathEffects.Stage.RECEIVED), "У другому ході блок відгукується"):
		check(run.battle.round_number == 2 and run.hero.block == 3, "Другий хід отримує саме 3 блоку")
		await get_tree().create_timer(0.16).timeout
		await capture("carry-received")
	await idle()
	check(await wait_for(func(): return not fx.visible), "Відгук другого ходу згасає")
	screen.refresh()
	check(not fx.visible, "Оновлення HUD не запускає перенесення повторно")
	shell.return_to_menu()

func verify_pair(hand: Array, initial_block: int, bonus: int, damage: int,
		sources: Array[Vector2i], label: String) -> void:
	if not open_fixture(hand, initial_block):
		return
	var fx: OathEffects = screen.hud.guardian_oath_effects
	for card: String in hand:
		prepare(card)
	check(fx.links == sources, "Джерело бонусу відповідає порядку й наявному блоку · " + label)
	var preview: DungeonBattle.TurnResult = BattlePreview.calculate(screen.run.battle, [], true).result
	check(preview.enemy_hp_lost == damage and oath_bonus(preview) == bonus, "Прогноз атаки · " + label)
	if not fx.links.is_empty() and not captures.is_empty():
		await wait_for(func(): return screen.hud.arena.arrivals.is_empty())
		await get_tree().create_timer(0.29).timeout
		await capture(label + "-preview")
	screen.hud.battle_actions.end_turn_button.pressed.emit()
	if check(await wait_for(func(): return fx.stage == OathEffects.Stage.CONTACT), "Анімація контакту · " + label):
		var result: DungeonBattle.TurnResult = screen.hud.journal.active_summary
		check(result.enemy_hp_lost == damage and oath_bonus(result) == bonus, "Фактичний обмін · " + label)
		if not captures.is_empty():
			await get_tree().create_timer(0.10).timeout
			await capture(label + "-first")
			await get_tree().create_timer(0.13).timeout
			await capture(label + "-second")
	await idle()
	shell.return_to_menu()

func open_fixture(hand: Array, initial_block: int) -> bool:
	screen = RunView.instantiate()
	shell.add_child(screen)
	var run := screen.run
	if not check(run.start(19, "hardcore"), "Запустився звичайний бій"):
		return false
	shell.install_battle(screen)
	screen.enemy_intro.continue_button.pressed.emit()
	screen.get_node("Board").cancel_roll()
	run.encounter(GUARD)
	run.face = 1
	run.finish_roll(run.roll_id)
	if run.phase == Phase.MULLIGAN:
		run.command("keep", [], run.revision)
	run.battle.deck.hand.assign(hand)
	run.hero.block = initial_block
	screen.refresh()
	return true

func prepare(id: String) -> void:
	var index := screen.run.battle.deck.hand.find(id)
	if check(index >= 0, "Карта доступна · " + id):
		screen.hud.hand.get_child(index).pressed.emit()

func land() -> void:
	if screen.enemy_intro.visible:
		screen.enemy_intro.continue_button.pressed.emit()
	screen._on_landed(screen.run.roll_id)
	await idle()
	dismiss_lessons()

func dismiss_lessons() -> void:
	for index in 4:
		if not screen.battle_prompt.visible:
			break
		screen.battle_prompt.continue_button.pressed.emit()

func idle() -> void:
	check(await wait_for(func(): return not screen.resolving), "Хід доступний після анімації")

func wait_for(predicate: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + WAIT_MS
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return predicate.call()

func capture(label: String) -> void:
	if captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	check(frame.save_png(captures.path_join(label + ".png")) == OK, "Збережено кадр · " + label)

func oath_bonus(result: DungeonBattle.TurnResult) -> int:
	for attack in result.attacks:
		if attack.id == OATH_STRIKE:
			return attack.oath_block
	return 0

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
	return ok
