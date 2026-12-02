extends Control

signal action(key: String, value: Variant, version: int)
const Card := preload("res://game/ui/CardView.tscn")
const Phase := DungeonRun.Phase
@onready var actions := $Actions
@onready var choices := $ChoicesStone/Insets/Row/Choices
@onready var event_art := $ChoicesStone/Insets/Row/EventArt
@onready var hand := $Hand
@onready var info := $Info
@onready var intent_card := $Intent
@onready var journal := $BattleJournal
@onready var deck_motion := $DeckMotion
const ART := "res://game/assets/art/catacombs/overgrown/%s.webp"
var choice_mode := false
@onready var arena := $ArenaPlay
var selected: Array[int] = []

func _ready() -> void:
	arena.prepared.connect(func(index: int, version: int): action.emit("card", index, version))
	arena.returned.connect(func(index: int, version: int): action.emit("undo", index, version))

func render(run: DungeonRun) -> void:
	journal.sync_battle(run.battle, run.phase != Phase.ESCAPE)
	for container in [hand, actions, choices]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	selected.clear()
	var staged: Array[String] = []
	if run.battle:
		staged = run.battle.prepared
	arena.render(staged, run.revision, run.phase == Phase.PLAY)
	arena.visible = run.phase == Phase.PLAY
	choice_mode = run.phase in [Phase.ESCAPE, Phase.REWARD, Phase.CORRIDOR, Phase.TEMPLE]
	$ChoicesStone.visible = choice_mode
	var art := "temple" if run.phase == Phase.TEMPLE else "corridor"
	if run.phase == Phase.REWARD:
		art = "empowered_strike"
	if choice_mode:
		event_art.texture = load(ART % art)
	$Title.text = "Забуті Катакомби"
	$Dungeon.text = "Колода підземелля"
	$Draw.text = "Колода гравця"
	if run.battle == null:
		show_draw_stack(3)
	$Discard.text = "Скид"
	$Vital.text = "HP"
	$Blight.text = "Скверна · 0"
	$Energy.text = "Енергія"
	$Block.text = "Блок"
	$Attack.text = "Атака"
	$Status.text = "Стан"
	$EnemyHP.value = 0
	$EnemyVital.text = ""
	$Foe.text = "Ворог"
	intent_card.hide()
	$Portrait.texture = null
	if run.phase == Phase.START:
		info.text = "Брама → Роздоріжжя → Варта → Мовчазний Храм → Вартовий Печаті"
		if GameRoot.ready_to_play:
			option("Почати забіг","start",null,run)
		else:
			info.text = "Помилка даних · " + Registry.error
		return
	var phases := ["","Кидок маршруту","Намір ворога","Стартова рука","Хід героя","Втеча","Нагорода","Темний Коридор","Мовчазний Храм","Перемога","Поразка"]
	$Title.text = phases[run.phase]
	$Dungeon.text = "Колода підземелля\n%s · %d/5" % [run.rules.rooms[run.room],run.room+1]
	if run.room_face > 0:
		$Dungeon.text += " · d6 %d" % run.room_face
	$Dungeon.tooltip_text = " → ".join(run.rules.rooms)
	$Vital.text = "HP\n%d/%d" % [run.hero.hp,run.hero.hp_max]
	$Blight.text = "Скверна · %d" % run.cards.count("corruption")
	$Oath.tooltip_text = "За 1 збережену енергію перенесіть до %d одиниць блоку." % run.oath.carry
	if run.battle != null:
		display_battle(run)
	match run.phase:
		Phase.ROLL_ROOM: info.text = "Кидок маршруту   ·   1–3 Кістяний Пес   /   4–6 Темний Коридор"
		Phase.ROLL_INTENT: info.text = "Визначення наміру ворога…"
		Phase.MULLIGAN, Phase.PLAY: display_hand(run)
		Phase.ESCAPE:
			info.text = "Втеча додасть %d карти Скверни. Ви втратите нагороду цієї кімнати." % run.rules.escape_cost
			option("Залишитися","cancel",null,run)
			option("Підтвердити втечу","flee",null,run)
		Phase.REWARD:
			info.text = "Бій виграно. Оберіть одну нагороду."
			for id in run.rules.rewards:
				var reward := Registry.get_reward(id)
				var detail := Registry.get_card(reward.card).description as String if reward.has("card") else "+%d здоров’я" % reward.heal
				option("%s\n%s" % [reward.name,detail],"reward",id,run)
		Phase.CORRIDOR:
			var event := Registry.get_event("corridor")
			info.text = "Кубик · %d     Темний Коридор. Оберіть шлях." % run.face
			option("Короткий · %d Скверна, бій, +%d енергія" % [event.corruption,event.bonus],"shortcut",null,run)
			option("Обхід · %d енергії у Варті" % event.penalty,"detour",null,run)
		Phase.TEMPLE:
			var price := int(Registry.get_event("temple").price)
			info.text = "Скверна в колоді · %d     Для очищення потрібно понад %d здоров’я й карта Скверни." % [run.cards.count("corruption"),price]
			option("Пройти повз","leave",null,run)
			option("Очистити одну карту · −%d здоров’я" % price,"cleanse",null,run).disabled = run.hero.hp <= price or "corruption" not in run.cards
		Phase.WON, Phase.LOST:
			info.text = "Перемога · Печать зруйновано." if run.phase == Phase.WON else "Поразка · Носій Клятви поліг."
			option("Почати знову","start",null,run)

func display_battle(run: DungeonRun) -> void:
	var b := run.battle
	$Portrait.texture = load(ART % b.enemy.id)
	$Foe.text = b.enemy.name
	$EnemyHP.max_value = b.enemy.hp
	$EnemyHP.value = b.hp
	$EnemyVital.text = "%d / %d   ·   Блок %d" % [b.hp,b.enemy.hp,b.block]
	$Block.text = "Блок · %d" % run.hero.block
	$Attack.text = "Атака · +%d" % b.empower
	$Status.text = "Крок" if b.reserve > 0 and not b.attacked else "Стан · —"
	$Draw.text = "Колода гравця · %d" % b.deck.draw_pile.size()
	show_draw_stack(b.deck.draw_pile.size())
	$Discard.text = "Скид · %d" % b.deck.discard_pile.size()
	$Energy.text = "Енергія    %s    %d" % ["◆ ".repeat(run.hero.energy),run.hero.energy]
	$Energy.modulate = Color("#e5cd72")
	intent_card.visible = not b.intent.is_empty() and run.phase in [Phase.MULLIGAN, Phase.PLAY]
	if intent_card.visible:
		var detail := "Намір ворога · d6 %d\n%s" % [run.face, b.intent_description()]
		if b.enemy.seal:
			detail += "\nПечать готова" if b.seal else "\nПечать витрачена"
		intent_card.show_card(intent_art_id(b), b.intent.name, detail, "")

func intent_art_id(battle: DungeonBattle) -> String:
	return battle.intent.get("art_id", battle.enemy.id)

func display_hand(run: DungeonRun) -> void:
	var deck := run.battle.deck
	var changing := run.phase == Phase.MULLIGAN
	info.text = "Хід %d    ·    %s" % [run.battle.round_number,"Оберіть до двох карт для заміни" if changing else "Перетягніть карти на арену · «Кінець ходу» розігрує весь ряд"]
	for i in deck.hand.size():
		var c := Registry.get_card(deck.hand[i])
		var button := Card.instantiate() as Button
		hand.add_child(button)
		var reason := ""
		if c.card_type == "corruption":
			reason = "Лише скид"
		elif not changing and not run.hero.can_pay_energy(c.cost):
			reason = "Бракує енергії"
		button.show_card(c.id, c.name, c.description, "◆ %d" % c.cost)
		button.disabled = not reason.is_empty()
		if button.disabled:
			button.get_node("Picture").modulate = Color(0.52,0.52,0.52)
			button.tooltip_text += "\n" + reason
		if changing:
			button.toggle_mode = true
			button.toggled.connect(select_card.bind(i,button))
		else:
			button.drag_payload = {"source": arena, "index": i, "revision": run.revision}
			button.pressed.connect(prepare_from_hand.bind(i, run.revision, button))
	if changing:
		option("Підтвердити руку","keep",selected,run)
	else:
		if run.room != 4:
			option("Втекти","escape",null,run)
		option("Кінець ходу","end",null,run)

func prepare_from_hand(index: int, version: int, button: Button) -> void:
	var origin := button.global_position
	var staged_count: int = arena.staged.size()
	action.emit("card", index, version)
	if arena.revision != version and arena.staged.size() == staged_count + 1:
		arena.fly_from_hand(origin)

func select_card(on: bool, index: int, button: Button) -> void:
	if not on:
		selected.erase(index)
	elif selected.size() < 2:
		selected.append(index)
	else:
		button.set_pressed_no_signal(false)
	button.modulate = Color(1,0.83,0.55) if index in selected else Color.WHITE

func show_draw_stack(count: int) -> void:
	$DrawIcon.visible = count > 0
	$DrawMiddle.visible = count > 1
	$DrawBottom.visible = count > 2

func deal_hand(first: int, available: int) -> void:
	await deck_motion.deal(hand.get_children().slice(first), available)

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
	if key == "reward":
		var reward := Registry.get_reward(value)
		button.icon = load(ART % reward.get("card", "rest"))
		button.add_theme_constant_override("icon_max_width",28)
	var container: Container = choices if choice_mode else actions
	container.add_child(button)
	button.pressed.connect(action.emit.bind(key,value,run.revision))
	return button


func show_exchange(run: DungeonRun) -> void:
	journal.clear_summary()
	info.text = "Зіткнення карт"
	var origin: Vector2 = arena.get_global_transform().affine_inverse() * intent_card.global_position
	intent_card.hide()
	var battle := run.battle
	arena.resolve(intent_art_id(battle), battle.intent.name, battle.intent_description(), origin)

func show_turn_result(run: DungeonRun) -> void:
	var outcome := ""
	if run.phase in [Phase.REWARD, Phase.WON]:
		outcome = "Перемога"
	elif run.phase == Phase.LOST:
		outcome = "Поразка"
	journal.announce(run.battle, outcome, run.hero.hp)
