extends Node

const SCREEN := preload("res://game/RunScreen.tscn")
const P := DungeonRun.Phase
const AFTER_CONFIRM := {
	"oath_hall": P.ROLL_INTENT,
	"bone_altar": P.TARGET,
	"forgotten_diary": P.REWARD,
	"broken_seals": P.ROLL_INTENT,
	"temple": P.ROLL_INTENT,
	"corridor": P.ROLL_INTENT,
	"dim_stream": P.ROLL_INTENT,
}

var viewport: SubViewport
var checks := 0
var failures := 0

func _ready() -> void:
	verify.call_deferred()

func verify() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	add_child(viewport)
	for locale: String in Localization.LOCALES:
		Localization.apply_locale(locale)
		for id: String in AFTER_CONFIRM:
			await verify_event(id, locale)
	await verify_altar_fallback()
	viewport.queue_free()
	# Звуковому мікшеру потрібен час, щоб звільнити щойно запущене гарчання після закриття сцени.
	await get_tree().create_timer(0.1).timeout
	print("Примусові події · перевірок %d · помилок %d" % [checks, failures])
	get_tree().quit(int(failures > 0))

func open_event(id: String, hp: int) -> RunScreen:
	var screen := SCREEN.instantiate() as RunScreen
	viewport.add_child(screen)
	if not screen.run.start(19, "hardcore"):
		push_error("Не вдалося запустити штатний забіг Hardcore")
		get_tree().quit(2)
		return screen
	screen.run.route[1] = {"kind": "event", "id": id, "risky": true}
	screen.run.route[2] = {"kind": "battle", "id": "enemy_rotting_guard"}
	screen.run.hero.hp = hp
	screen.run.add_corruption(1)
	screen.run.next_room()
	screen.refresh()
	return screen

func verify_event(id: String, locale: String) -> void:
	var screen := open_event(id, 27)
	var run := screen.run
	var popup: Control = screen.hud.decision_popup
	var scope := "%s · %s" % [id, locale]
	for frame in 3:
		await get_tree().process_frame
	var button: Button = popup.forced_event_ok
	var summary: Label = popup.forced_event_summary
	var art: TextureRect = popup.diary_art if id == "forgotten_diary" else popup.event_art
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var choice: String = Registry.get_event(id).forced
	check(run.phase == P.EVENT and run.room == 1 and popup.visible and art.is_visible_in_tree()
		and art.texture == CatacombArt.texture(id) and popup.heading.text == ContentText.title("event", id)
		and popup.event_description.text == ContentText.field("event", id, "description")
		and not popup.event_choices.visible and not popup.target_scroll.visible and not popup.reward_body.visible
		and not screen.hud.message_stone.visible and screen.hud.info.text.is_empty(),
		"Видно опис і власну ілюстрацію без списку дій · " + scope)
	check(button.has_focus() and button.text == ("ОК" if locale == "uk" else "OK")
		and summary.text.contains(ContentText.choice(id, choice)) and bounds.encloses(button.get_global_rect())
		and summary.get_global_rect().position.y >= popup.event_description.get_global_rect().end.y
		and summary.get_visible_line_count() == summary.get_line_count(), "Повний текст під описом і доступне ОК · " + scope)
	var revision := run.revision
	var rng_state := run.rng.state
	check(not run.command("event", Registry.get_event(id).safe, revision)
		and not run.command("confirm_event", null, revision - 1) and not run.command("back", null, revision)
		and run.revision == revision and run.rng.state == rng_state and run.hero.hp == 27
		and run.cards.count("corruption") == 1 and run.notices.is_empty(), "Подія чекає чинного ОК без витрат · " + scope)
	press_enter()
	check(run.phase == AFTER_CONFIRM[id] and run.revision == revision + 1 and not popup.forced_event.is_visible_in_tree()
		and not run.command("confirm_event", null, revision) and not screen.hud.message_stone.is_visible_in_tree(),
		"ОК продовжує подію рівно один раз, її наслідки не повторюються в HUD · " + scope)
	if id == "oath_hall":
		await verify_oath_hall_mulligan(screen, scope)
	if id == "bone_altar":
		check(run.selection_forced and popup.target_scroll.visible and not popup.back.visible and popup.confirm.disabled
			and run.hero.hp == 27 and run.cards.count("corruption") == 1, "Спершу обирається карта для жертви · " + scope)
		var count := run.cards.size()
		var first: Button = popup.target_grid.get_child(0)
		first.button_pressed = true
		popup.confirm.pressed.emit()
		check(run.hero.hp == 23 and run.cards.size() == count - 1 and run.cards.count("corruption") == 1,
			"Підтвердження жертви стягує 4 HP і прибирає звичайну карту · " + scope)
	if id == "corridor":
		check(run.room == 1 and run.battle.enemy.id == run.reserve_enemy and screen.enemy_intro.visible,
			"ОК у Коридорі відкриває попап резервного ворога · " + scope)
		await verify_opening_prompts(screen, scope)
	screen.free()

func verify_opening_prompts(screen: RunScreen, scope: String) -> void:
	var run := screen.run
	var hud := screen.hud
	check(hud.info.text.is_empty() and not hud.message_stone.visible,
		"За попапом ворога немає фонового повідомлення · " + scope)
	screen.enemy_intro.continue_button.pressed.emit()
	var expected_bounds := Rect2(310.0, 123.32, 660.0, 69.6)
	check(run.phase == P.ROLL_INTENT and hud.info.is_visible_in_tree() and hud.info.text == Localization.text("hud.rolling")
		and hud.message_stone.get_global_rect().is_equal_approx(expected_bounds),
		"Підказка наміру починається на погодженій висоті · " + scope)
	await screen._on_landed(run.roll_id)
	await get_tree().process_frame
	var mulligan_hint := Localization.quantity("hud.mulligan_hint", run.battle.mulligan_free, {"hp": run.battle.mulligan_hp_cost})
	check(run.phase == P.MULLIGAN and hud.info.is_visible_in_tree() and hud.info.text == mulligan_hint
		and hud.mulligan_confirm.is_visible_in_tree() and hud.message_stone.get_global_rect().is_equal_approx(expected_bounds),
		"Стартова рука лишається на тій самій висоті без повтору події · " + scope)

func verify_oath_hall_mulligan(screen: RunScreen, scope: String) -> void:
	var run := screen.run
	var hud := screen.hud
	await verify_opening_prompts(screen, scope)
	check(run.notices.size() == 1 and run.cards.count("corruption") == 2 and run.hero.energy == run.hero.energy_max + 1,
		"Зал Присяг додає Скверну та дає +1 енергію на першому ході · " + scope)
	run.notices.append({"kind": "no_rewards"})
	screen.refresh()
	check(hud.info.is_visible_in_tree() and hud.info.text == Localization.text("notice.no_rewards"),
		"Інше сповіщення залишається видимим на стартовій руці · " + scope)
	var message_bounds: Rect2 = hud.message_stone.get_global_rect()
	await hud.arena_notice_timer.timeout
	await get_tree().process_frame
	screen.refresh()
	var mulligan_hint := Localization.quantity("hud.mulligan_hint", run.battle.mulligan_free, {"hp": run.battle.mulligan_hp_cost})
	check(hud.info.is_visible_in_tree() and hud.info.text == mulligan_hint
		and hud.message_stone.get_global_rect().is_equal_approx(message_bounds),
		"Сповіщення не повторюється після оновлення, у тій самій рамці видно стартову руку · " + scope)
	check(run.command("keep", [], run.revision) and run.command("end", null, run.revision),
		"Після підтвердження руки завершується перший хід · " + scope)
	run.finish_roll(run.roll_id)
	check(run.battle.round_number == 2 and run.hero.energy == run.hero.energy_max + 1
		and run.battle.event_energy(3) == 0, "Бонус енергії діє на другому ході й вичерпується · " + scope)

func verify_altar_fallback() -> void:
	Localization.apply_locale("uk")
	viewport.size = Vector2i(1920, 1080)
	var screen := open_event("bone_altar", 4)
	var run := screen.run
	var popup: Control = screen.hud.decision_popup
	for frame in 3:
		await get_tree().process_frame
	var summary: Label = popup.forced_event_summary
	check(run.phase == P.EVENT and run.hero.hp == 4 and run.cards.count("corruption") == 1
		and summary.text.contains("Пройти") and summary.text.contains("Скверна +1")
		and summary.text.contains("Потрібно щонайменше 5 HP"), "Недоступна жертва пояснює примусовий прохід до ОК")
	var revision := run.revision
	screen.prepare_for_pause()
	get_tree().paused = true
	popup.forced_event_ok.pressed.emit()
	check(run.revision == revision and run.phase == P.EVENT and run.cards.count("corruption") == 1,
		"Пауза блокує застосування примусової дії")
	Localization.apply_locale("en")
	screen.prepare_to_resume(true)
	get_tree().paused = false
	screen.restore_focus_after_pause(popup.forced_event_ok)
	check(popup.forced_event_ok.has_focus() and summary.text.contains("Blight +1")
		and summary.get_visible_line_count() == summary.get_line_count(), "Переклад відкритого попапу зберігає фокус і повний текст")
	press_enter()
	check(run.room == 2 and run.phase == P.ROLL_INTENT and run.hero.hp == 4 and run.cards.count("corruption") == 2,
		"ОК застосовує запасну дію без втрати HP чи вибору карти")
	screen.free()

func press_enter() -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = pressed
		viewport.push_input(key, true)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
