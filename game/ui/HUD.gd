extends Control

signal action(key: String, value: Variant, version: int)
const Card := preload("res://game/ui/CardView.tscn")
const Phase := DungeonRun.Phase

@onready var actions := $Actions
@onready var battle_actions := $BattleActions
@onready var choice_panel := $ChoicesStone
@onready var decision_popup := $RunDecisionPopup
@onready var scene_mouse_behavior := mouse_behavior_recursive
@onready var scene_focus_behavior := focus_behavior_recursive
@onready var difficulty_picker: OptionButton = $Difficulty
@onready var hand := $Hand
@onready var info := $Info
@onready var title: Label = $TopStrip/PhaseStone/Title
@onready var notice_stone: PanelContainer = $TopStrip/NoticeStone
@onready var notice: Label = $TopStrip/NoticeStone/Notice
@onready var status_help: PanelContainer = $StatusStone/StatusHelp
@onready var intent_card := $Intent
@onready var journal := $BattleJournal
@onready var deck_motion := $DeckMotion
@onready var dungeon_backs: Array[TextureRect] = [$DungeonBackIcon, $DungeonBackMiddle, $DungeonBackBottom]
@onready var discard_cards: Array[Button] = [$DiscardIcon, $DiscardMiddle, $DiscardBottom]
@onready var arena := $ArenaPlay
@onready var vitality_material: ShaderMaterial = $Orb/OrbGlaze.material
var selected: Array[int] = []
var mulligan_confirm: Button
var sign_active := false

func _ready() -> void:
	arena.prepared.connect(func(index: int, version: int): action.emit("card", index, version))
	arena.returned.connect(func(index: int, version: int): action.emit("undo", index, version))
	choice_panel.action.connect(action.emit)
	decision_popup.action.connect(action.emit)
	battle_actions.action.connect(action.emit)
	for id in ContentCheck.PROFILES:
		if not Registry.difficulty_profiles.has(id):
			continue
		difficulty_picker.add_item(Registry.difficulty_profiles[id].name)
		difficulty_picker.set_item_metadata(difficulty_picker.item_count - 1, id)
		if id == "normal":
			difficulty_picker.select(difficulty_picker.item_count - 1)

func render(run: DungeonRun, retain_prepared_row: bool = false) -> void:
	journal.sync_battle(run.battle, run.phase != Phase.ESCAPE)
	for container in [hand, actions]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	selected.clear()
	var staged: Array[String] = []
	var hand_count := 0
	if run.battle:
		staged = run.battle.prepared
		hand_count = run.battle.deck.hand.size()
	hand.sync_slots(hand_count, staged.size(), run.phase in [Phase.PLAY, Phase.ESCAPE])
	arena.render(staged, run.revision, run.phase == Phase.PLAY, retain_prepared_row)
	arena.visible = run.phase == Phase.PLAY
	render_decisions(run)
	battle_actions.render(run)
	difficulty_picker.visible = GameRoot.ready_to_play and run.phase in [Phase.START, Phase.WON, Phase.LOST]
	title.text = "Забуті Катакомби"
	show_dungeon_stack(run)
	notice_stone.visible = not run.notice.is_empty() and not decision_popup.visible
	notice.text = run.notice
	$Draw.text = "Колода гравця"
	if run.battle == null:
		show_draw_stack(3)
		show_discard_stack([])
		sign_active = false
		status_help.hide()
	$Blight.text = "Скверна · 0"
	$Energy.text = "Енергія"
	$Block.text = "Блок"
	$Attack.text = "Атака"
	$Status.text = "Стан"
	$EnemyHP.value = 0
	$EnemyVital.text = ""
	$Foe.text = "Ворог"
	intent_card.hide()
	var oath := run.oath
	if oath.is_empty():
		oath = Registry.get_oath(Registry.get_player_archetype("oathbearer").get("starting_oath", ""))
	$Oath.visible = not oath.is_empty()
	if $Oath.visible:
		$Oath.show_card("vow", oath.name, "За 1 збережену енергію перенесіть до %d одиниць блоку." % oath.carry,
			-1, {"carry": oath.carry})
	$Portrait.texture = null
	if run.phase == Phase.START:
		update_vitality(0, 0)
		if GameRoot.ready_to_play:
			info.text = "Оберіть складність і почніть забіг."
			offer_start("Почати забіг", run)
		else:
			info.text = "Помилка даних · " + Registry.error
		return
	var phases := ["", "Намір ворога", "Стартова рука", "Хід героя", "Втеча", "Нагорода",
		"Подія", "Вибір карти", "Перемога", "Поразка"]
	title.text = phases[run.phase]
	update_vitality(run.hero.hp, run.hero.hp_max)
	$Blight.text = "Скверна · %d" % run.cards.count("corruption")
	if run.battle != null:
		display_battle(run)
		show_discard_stack(run.battle.deck.discard_pile)
	match run.phase:
		Phase.ROLL_INTENT: info.text = "Визначення наміру ворога…"
		Phase.MULLIGAN, Phase.PLAY:
			display_hand(run)
			deck_motion.bind_return_targets(hand)
		Phase.ESCAPE:
			info.text = "Втеча додасть Скверну (+%d) і завершить бій без нагороди." % run.escape_price()
		Phase.REWARD: info.text = ""
		Phase.EVENT:
			info.text = Registry.get_event(run.current_room().id).name
		Phase.TARGET:
			info.text = "Оберіть карти для видалення."
		Phase.WON, Phase.LOST:
			info.text = "Перемога · Печать зруйновано." if run.phase == Phase.WON else "Поразка · Носій Клятви поліг."
			offer_start("Почати знову", run)

func render_decisions(run: DungeonRun) -> void:
	var modal_open: bool = decision_popup.covers(run)
	if modal_open:
		journal.panel.hide()
		status_help.hide()
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED if modal_open else scene_mouse_behavior
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED if modal_open else scene_focus_behavior
	choice_panel.render(run)
	decision_popup.render(run)

func update_vitality(current_hp: int, maximum_hp: int) -> void:
	var level := clampf(float(current_hp) / maximum_hp, 0.0, 1.0) if maximum_hp > 0 else 1.0
	vitality_material.set_shader_parameter("fill_ratio", level)
	$Vital.text = "HP\n%d/%d" % [current_hp, maximum_hp] if maximum_hp > 0 else "HP"

func display_battle(run: DungeonRun) -> void:
	var b := run.battle
	$Portrait.texture = CatacombArt.texture(b.enemy.id)
	$Foe.text = b.enemy.name
	$EnemyHP.max_value = b.enemy.hp
	$EnemyHP.value = b.hp
	$EnemyVital.text = "%d / %d   ·   Блок %d" % [b.hp,b.enemy.hp,b.block]
	$Block.text = "Блок · %d" % run.hero.block
	$Attack.text = "Атака · %+d" % (b.empower + b.attack_modifier)
	sign_active = b.first_hit_reduction > 0
	$Status.text = "Знак" if sign_active else "Стан · —"
	if not sign_active:
		status_help.hide()
	$Draw.text = "Колода гравця\n%d" % b.deck.draw_pile.size()
	show_draw_stack(b.deck.draw_pile.size())
	$Energy.text = "Енергія    %s    %d" % ["◆ ".repeat(run.hero.energy),run.hero.energy]
	$Energy.modulate = Color("#e5cd72")
	intent_card.visible = not b.intent.is_empty() and run.phase in [Phase.MULLIGAN, Phase.PLAY]
	if intent_card.visible:
		var detail := "Намір ворога · d6 %d\n%s" % [run.face, b.intent_description()]
		if b.enemy.seal:
			detail += "\nПечать готова" if b.seal else "\nПечать витрачена"
		intent_card.show_card(intent_art_id(b), b.intent.name, detail, -1, b.intent)

func show_status_help() -> void:
	status_help.visible = sign_active and not decision_popup.visible

func intent_art_id(battle: DungeonBattle) -> String:
	return battle.intent.get("art_id", battle.enemy.id)

func display_hand(run: DungeonRun) -> void:
	var deck := run.battle.deck
	var changing := run.phase == Phase.MULLIGAN
	info.text = "Хід %d · Перетягніть карти на арену і підтвердьте ряд" % run.battle.round_number
	for i in deck.hand.size():
		var c := Registry.get_card(deck.hand[i])
		var button := Card.instantiate() as Button
		hand.add_child(button)
		hand.place_card(button, i)
		var reason := ""
		if not changing:
			if c.card_type == "corruption":
				reason = "Лише скид"
			elif not run.hero.can_pay_energy(c.cost):
				reason = "Бракує енергії"
		button.show_card(c.id, c.name, c.description, int(c.cost))
		button.disabled = not reason.is_empty()
		if button.disabled:
			button.get_node("Picture").modulate = Color(0.52,0.52,0.52)
			button.tooltip_text += "\n" + reason
		if changing:
			button.toggle_mode = true
			button.toggled.connect(select_card.bind(i, button, run))
		else:
			button.drag_payload = {"source":arena, "index":i, "revision":run.revision, "scale":button.scale}
			button.pressed.connect(prepare_from_hand.bind(i, run.revision, button))
	if changing:
		mulligan_confirm = option("Залишити руку", "keep", selected, run)
		update_mulligan(run)

func prepare_from_hand(index: int, version: int, button: Button) -> void:
	var origin := button.global_position
	var start_scale := button.scale
	var staged_count: int = arena.staged.size()
	action.emit("card", index, version)
	if arena.revision != version and arena.staged.size() == staged_count + 1:
		arena.fly_from_hand(origin, start_scale)

func select_card(on: bool, index: int, button: Button, run: DungeonRun) -> void:
	var rejected := ""
	if not on:
		selected.erase(index)
	else:
		var battle := run.battle
		var replacements := battle.deck.draw_pile.size() + battle.deck.discard_pile.size()
		if selected.size() < mini(battle.mulligan_limit, replacements):
			selected.append(index)
		else:
			button.set_pressed_no_signal(false)
			rejected = "Досягнуто ліміту заміни або бракує карт."
	button.set_selection_highlight(index in selected)
	update_mulligan(run, rejected)

func update_mulligan(run: DungeonRun, hint := "") -> void:
	var preview := run.battle.mulligan_preview(selected)
	mulligan_confirm.disabled = not preview.reason.is_empty()
	mulligan_confirm.text = "Залишити руку" if selected.is_empty() else "Замінити · %d HP" % preview.cost
	if not preview.reason.is_empty():
		hint = preview.reason
	elif hint.is_empty():
		hint = "%s звичайні карти безкоштовно · решта й Скверна по %d HP" % [
			"Дві" if run.battle.mulligan_free == 2 else str(run.battle.mulligan_free), run.battle.mulligan_hp_cost]
	info.text = hint

func show_draw_stack(count: int) -> void:
	$DrawIcon.visible = count > 0
	$DrawMiddle.visible = count > 1
	$DrawBottom.visible = count > 2

func show_discard_stack(ids: Array[String]) -> void:
	var top_first: Array[String] = ids.duplicate()
	top_first.reverse()
	var names := PackedStringArray()
	for i in discard_cards.size():
		discard_cards[i].visible = i < top_first.size()
	for i in top_first.size():
		var id := top_first[i]
		var model := Registry.get_card(id)
		var title := String(model.get("name", id))
		names.append(title)
		if i < discard_cards.size():
			discard_cards[i].show_card(id, title, "", int(model.cost))
	$Discard.text = "Скид\n%d" % ids.size()
	$Discard.tooltip_text = "\n".join(names)

func show_dungeon_stack(run: DungeonRun) -> void:
	var entry := run.current_room()
	var remaining := run.route.size() - run.room
	if entry.is_empty():
		remaining = dungeon_backs.size()
	elif run.phase in [Phase.REWARD, Phase.WON]:
		remaining -= 1
	for i in dungeon_backs.size():
		dungeon_backs[i].visible = i < remaining
	$Dungeon.text = "Колода\nпідземелля"
	if not entry.is_empty():
		var name: String = Registry.get_event(entry.id).name if entry.kind == "event" else Registry.get_enemy(entry.id).name
		$Dungeon.text = "Кімната %d/%d\n%s" % [run.room + 1, run.route.size(), run.profile.name]
		$Dungeon.tooltip_text = name + "\n" + $Dungeon.text
	else:
		$Dungeon.tooltip_text = "Колода підземелля"

func deal_hand(first: int, available: int) -> void:
	await deck_motion.deal(hand.get_children().slice(first), available)

func hand_card_played(index: int) -> void:
	hand.play_card(index)
	deck_motion.hand_card_removed(index)

func return_to_hand(index: int, run: DungeonRun) -> void:
	var proxy: Control = deck_motion.make_proxy(arena.staged[index])
	arena.remove_returned_card(index)
	hand.return_card(index)
	render(run, true)
	deck_motion.return_to_hand(proxy, hand.get_child(-1))

func discard_hand(indices: Variant = null) -> Tween:
	var cards: Array[Node] = hand.get_children()
	if indices == null:
		return deck_motion.discard(cards)
	var selected_cards: Array[Node] = []
	for index in indices:
		selected_cards.append(cards[index])
	return deck_motion.discard(selected_cards)

func option(title: String, key: String, value: Variant, run: DungeonRun) -> Button:
	var button := Button.new()
	button.text = title
	actions.add_child(button)
	button.pressed.connect(action.emit.bind(key, value, run.revision))
	return button

func offer_start(title: String, run: DungeonRun) -> void:
	var button := Button.new()
	button.text = title
	actions.add_child(button)
	var version := run.revision
	button.pressed.connect(func():
		action.emit("start", difficulty_picker.get_selected_metadata(), version)
	)

func show_exchange(run: DungeonRun) -> void:
	journal.clear_summary()
	info.text = "Зіткнення карт"
	var origin: Vector2 = arena.get_global_transform().affine_inverse() * intent_card.global_position
	intent_card.hide()
	var battle := run.battle
	arena.resolve(intent_art_id(battle), battle.intent.name, battle.intent_description(), origin, battle.intent)

func show_turn_result(run: DungeonRun, finished_battle: DungeonBattle) -> void:
	var outcome := ""
	if finished_battle.hp == 0 and run.hero.hp > 0:
		outcome = "Перемога"
	elif run.phase == Phase.LOST:
		outcome = "Поразка"
	journal.announce(finished_battle, outcome, run.hero.hp)
