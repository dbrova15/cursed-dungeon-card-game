extends Node

const Shell := preload("res://game/bootstrap/GameShell.tscn")
const RunView := preload("res://game/RunScreen.tscn")
const GUARD := "enemy_rotting_guard"
const SLAVE := "enemy_forgotten_slave"
const PHASE := DungeonRun.Phase
const CAPTIONS_EN := {
	"01-boost-full": "Vow → Strike · full block",
	"02-boost-partial": "Vow → Defend → Strike · the bonus goes to Strike",
	"03-partial": "Partial block · sparks and a wound",
	"04-direct": "Direct hit · steel and a wound",
	"05-victory": "Finisher · card falls, dust and frame chips",
	"06-double": "Frenzied Assault · two impacts and a breach",
}

var shell: Node
var screen: RunScreen
var checks := 0
var failures := 0
var labels: Label
var capture_dir := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	verify.call_deferred()

func verify() -> void:
	var args := OS.get_cmdline_user_args()
	Localization.apply_locale("en" if "en" in args else "uk")
	if "video" in args:
		_make_labels()
	for arg in args:
		if arg.begins_with("frames=") and DisplayServer.get_name() != "headless":
			capture_dir = arg.trim_prefix("frames=")
			DirAccess.make_dir_recursive_absolute(capture_dir)
	shell = Shell.instantiate()
	shell.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(shell)
	await get_tree().process_frame
	await _exchange("01-boost-full", GUARD, 1, 28, 4, ["vow", "strike"], 7, 0, 1, "Обітниця → Удар · повний блок")
	await _exchange("02-boost-partial", GUARD, 1, 28, 0, ["vow", "defend", "strike"], 7, 0, 1, "Обітниця → Захист → Удар")
	await _exchange("03-partial", GUARD, 1, 28, 0, ["vow", "strike"], 3, 4, 1, "Частковий блок · іскри й рана")
	await _exchange("04-direct", GUARD, 1, 28, 0, ["strike"], 0, 7, 1, "Пряме влучання · сталь і рана", true)
	await _exchange("05-victory", GUARD, 1, 2, 7, ["strike"], 7, 0, 1, "Добивання · карта Сторожа, пил і відкол оправи")
	await _exchange("06-double", SLAVE, 3, 24, 7, ["strike"], 6, 6, 2, "Шалений напад · два контакти й пролом")
	if labels == null:
		await _verify_link_changes()
	shell.menu_music.stop()
	shell.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("Еталон бойових анімацій · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func _exchange(id: String, enemy: String, face: int, enemy_hp: int, block: int, order: Array[String],
		absorbed: int, lost: int, impact_count: int, label: String, early := false) -> void:
	if not _open_fight(enemy, face, enemy_hp, block, order):
		return
	_caption(id, label)
	var hud = screen.hud
	var readiness: Array[int] = []
	hud.arena.contact.connect(func(): readiness.append(Engine.get_process_frames()), CONNECT_ONE_SHOT)
	hud.arena.settled.connect(func(): readiness.append(Engine.get_process_frames()), CONNECT_ONE_SHOT)
	await _prepare(order, early)
	if not capture_dir.is_empty() and "vow" in order:
		await get_tree().create_timer(0.20).timeout
		await _capture(id + "-forecast")
	var start := Engine.get_process_frames()
	await _activate(hud.battle_actions.end_turn_button)
	check(screen.resolving, id + " · «Кінець ходу» запустив обмін")
	if labels == null and enemy == GUARD:
		var reference = hud.guardian_reference
		check(await _wait_for(func(): return reference.stage == reference.Stage.CONTACT),
			id + " · відтворено контакт еталона")
		check(reference.victorious == (enemy_hp == 2), id + " · кульмінація відповідає результату")
	if not capture_dir.is_empty():
		await _wait_for(func(): return not readiness.is_empty())
		await get_tree().create_timer(0.14 if id != "05-victory" else 0.24).timeout
		await _capture(id + "-contact")
	check(await _wait_for(func(): return not screen.resolving), id + " · обмін завершився")
	var ready := Engine.get_process_frames()
	var result := screen.run.battle.turn_history.back() as DungeonBattle.TurnResult
	if readiness.size() == 2:
		print("TIMING %s %d %d %d" % [id, readiness[0] - start, readiness[1] - start, ready - start])
	check(readiness.size() == 2, id + " · арена подала один контакт і сигнал завершення")
	check(result != null and result.hero_block_used == absorbed and result.hero_hp_lost == lost,
		id + " · результат поглинання й рани")
	if result != null and impact_count > 1:
		check(result.incoming_impacts.size() == impact_count, id + " · фактичні окремі удари")
	if result != null and "vow" in order:
		check(result.attacks[0].index == order.find("strike") and result.attacks[0].empower == 3,
			id + " · підтверджений бонус на потрібному індексі")
	if labels == null:
		check(hud.guardian_reference.stage == hud.guardian_reference.Stage.IDLE, id + " · графіку прибрано")
	else:
		await get_tree().create_timer(0.33).timeout
	shell.return_to_menu()
	await get_tree().process_frame

func _verify_link_changes() -> void:
	if not _open_fight(GUARD, 1, 28, 0, ["strike", "vow", "defend"]):
		return
	var hud = screen.hud
	var link = hud.guardian_reference.vow
	await _prepare(["strike", "vow"], true)
	check(link.links.is_empty() and link.pending == [1], "Удар перед Обітницею лишає іскру на джерелі")
	hud.arena.staged[0].pressed.emit()
	check(link.links.is_empty() and link.pending == [0], "Після повернення Удару іскра очікує на Обітниці")
	check(await _wait_for(func(): return hud.deck_motion.active_returns.is_empty()), "Удар повернувся в руку")
	await _prepare(["defend", "strike"], true)
	check(link.links == [Vector2i(0, 2)] and link.pending.is_empty(), "Іскра оминає проміжний Захист")
	check(await _wait_for(func(): return link.elapsed > 0.10), "Іскра почала рух після посадки ряду")
	var elapsed: float = link.elapsed
	hud.display_battle(screen.run)
	check(elapsed == link.elapsed, "Повторний рендер прогнозу не запускає іскру знову")
	shell.open_pause()
	await get_tree().process_frame
	await get_tree().process_frame
	check(get_tree().paused and link.elapsed == elapsed, "Пауза зупиняє іскру")
	shell.resume_run()
	check(await _wait_for(func(): return link.elapsed > elapsed), "Після паузи іскра продовжує рух")
	hud.arena.staged[1].pressed.emit()
	check(link.links == [Vector2i(0, 1)], "Після повернення Захисту зв’язок веде до нового індексу Удару")
	hud.arena.staged[0].pressed.emit()
	check(link.links.is_empty() and link.pending.is_empty() and not link.visible,
		"Повернення Обітниці прибирає шлях іскри")
	shell.return_to_menu()
	await get_tree().process_frame

func _open_fight(enemy: String, face: int, enemy_hp: int, block: int, cards: Array[String],
		seal_override := -1) -> bool:
	screen = RunView.instantiate()
	shell.add_child(screen)
	var run := screen.run
	if not run.start(19, "hardcore"):
		check(false, "Старт контрольного бою")
		return false
	run.record_history = false
	shell.install_battle(screen)
	screen.enemy_intro.continue_button.pressed.emit()
	screen.get_node("Board").cancel_roll()
	run.encounter(enemy)
	run.battle.hp = enemy_hp
	if seal_override >= 0:
		run.battle.seal = seal_override == 1
	run.face = face
	run.finish_roll(run.roll_id)
	if run.phase == PHASE.MULLIGAN:
		run.command("keep", [], run.revision)
	run.battle.deck.hand.assign(cards)
	run.hero.hp = 32
	run.hero.block = block
	screen.refresh()
	return check(run.phase == PHASE.PLAY, "Контрольний бій відкрив підготовку карт")

func _prepare(order: Array[String], early: bool) -> void:
	var hud = screen.hud
	for id in order:
		var index := screen.run.battle.deck.hand.find(id)
		await _activate(hud.hand.get_child(index))
		if not early:
			check(await _wait_for(func(): return hud.arena.arrivals.is_empty()),
				id + " · карта дісталася арени")
			if labels != null:
				await get_tree().create_timer(0.52 if id == "strike" else 0.28).timeout

func _activate(button: Button) -> void:
	if labels == null and capture_dir.is_empty():
		button.pressed.emit()
	else:
		# Відеопроба проходить через звичайну обробку координат і кліків HUD.
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = button.get_global_rect().get_center()
		click.pressed = true
		get_viewport().push_input(click, true)
		click.pressed = false
		get_viewport().push_input(click, true)
		await get_tree().process_frame

func _wait_for(predicate: Callable) -> bool:
	var remaining := 9.0
	while not predicate.call() and remaining > 0.0:
		await get_tree().process_frame
		remaining -= get_process_delta_time()
	return predicate.call()

func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_png(capture_dir.path_join(name + ".png")) == OK, "Збережено кадр " + name)

func _make_labels() -> void:
	var curtain := CanvasLayer.new()
	curtain.layer = 24
	add_child(curtain)
	labels = Label.new()
	labels.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	labels.offset_top = -42.0
	labels.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	labels.add_theme_font_size_override("font_size", 20)
	labels.add_theme_color_override("font_color", Color("fff0ce"))
	labels.add_theme_color_override("font_outline_color", Color("15110c"))
	labels.add_theme_constant_override("outline_size", 9)
	curtain.add_child(labels)

func _caption(id: String, caption: String) -> void:
	if labels == null:
		return
	print("VIDEO %s %d" % [id, Engine.get_process_frames()])
	labels.text = caption if TranslationServer.get_locale().begins_with("uk") else CAPTIONS_EN[id]

func check(value: bool, message: String) -> bool:
	checks += 1
	if not value:
		failures += 1
		push_error(message)
	return value
