extends Control

signal action(key: String, value: Variant, version: int)
const PreparedCards := preload("res://game/ui/PreparedCardsData.gd")
const HeroEffects := preload("res://game/ui/HeroEffectsData.gd")
const Card := preload("res://game/ui/CardView.tscn")
const INFECTED_WHISPER_ID := "enemy_catacomb_whisper_infected_whisper"
const ROT_WAVE_ID := "enemy_catacomb_whisper_rot_wave"
const Phase := DungeonRun.Phase
const PHASE_LABELS := [
	"menu.title", "phase.intent", "phase.mulligan", "phase.play", "phase.escape",
	"phase.reward", "phase.event", "phase.target", "phase.won", "phase.lost"
]

@export var enemy_portrait_overrides: Dictionary[String, Texture2D]
@export var mulligan_replace_icon: Texture2D

@onready var enemy_phase_stone: PanelContainer = $EnemyPhaseStone
@onready var enemy_phase: Label = $EnemyPhaseStone/EnemyPhase
@onready var demo_ending: PanelContainer = $EndingCenter/DemoEnding
@onready var ending_result: Label = $EndingCenter/DemoEnding/Insets/Text/Result
@onready var ending_heading: Label = $EndingCenter/DemoEnding/Insets/Text/Heading
@onready var ending_story: Label = $EndingCenter/DemoEnding/Insets/Text/Story
@onready var ending_menu: Button = $EndingCenter/DemoEnding/Insets/Text/MainMenu
@onready var actions := $Actions
@onready var battle_actions := $BattleActions
@onready var mulligan_action: Control = $MulliganAction
@onready var mulligan_caption: Label = $MulliganAction/Caption
@onready var mulligan_confirm: Button = $MulliganAction/Confirm
@onready var choice_panel := $ChoicesStone
@onready var decision_popup := $RunDecisionPopup
@onready var scene_mouse_behavior := mouse_behavior_recursive
@onready var scene_focus_behavior := focus_behavior_recursive
@onready var hand := $Hand
@onready var info := $Info
@onready var message_stone: Panel = $MessageStone
@onready var message_top := message_stone.position.y
@onready var turn_hint_stone: Panel = $TurnHintStone
@onready var turn_hint_top := turn_hint_stone.position.y
@onready var pause_slot: Control = $TopStrip/Content/PauseSlot
@onready var title: Label = $TopStrip/Content/PhaseStone/Title
@onready var turn_number: Label = $TopStrip/Content/PhaseStone/Round
@onready var notice_stone: PanelContainer = $NoticeStone
@onready var notice: Label = $NoticeStone/Notice
@onready var intent_card := $Intent
@onready var journal := $BattleJournal
@onready var deck_motion := $DeckMotion
@onready var dungeon_backs: Array[TextureRect] = [$DungeonBackIcon, $DungeonBackMiddle, $DungeonBackBottom]
@onready var discard_cards: Array[TextureRect] = [$DiscardIcon, $DiscardMiddle, $DiscardBottom]
@onready var arena := $ArenaPlay
@onready var hero_vitals: HeroVitals = $HeroVitals
@onready var navigation := $RunFocus
@onready var hero_statuses := $TopStrip/Content/HeroStatuses
@onready var enemy_statuses := $EnemyStatuses
@onready var turn_forecast: PanelContainer = $TurnForecast
@onready var card_summary := %CardSummary
@onready var next_turn_preview: Control = %NextTurnPreview
@onready var hero_effects := $TopStrip/Content/HeroEffects
var selected: Array[int] = []
var mulligan_revision := 0
var ending_revision := 0
var focus_before_pause: int
var popup_focus_before_pause: int

func _ready() -> void:
	arena.prepared.connect(func(index: int, version: int): action.emit("card", index, version))
	arena.returned.connect(func(index: int, version: int): action.emit("undo", index, version))
	choice_panel.action.connect(action.emit)
	decision_popup.action.connect(action.emit)
	battle_actions.action.connect(action.emit)
	for view in [hero_statuses, enemy_statuses, card_summary, hero_effects]:
		view.pressed.connect(navigation.toggle_details.bind(view))
	localize_static_text()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not get_tree().paused:
		localize_static_text()

func localize_static_text() -> void:
	journal.button.accessibility_name = Localization.text("hud.journal")
	journal.button.tooltip_text = Localization.text("hud.journal_hint")
	$ArenaPlay/DropHint.text = Localization.text("hud.drop")
	$Hero.text = ContentText.title("selection.hero", CharacterCatalog.DEFAULT_ID)
	$Hero.tooltip_text = ContentText.field("hero", "oathbearer", "description")

func set_pause_focus_blocked(blocked: bool) -> void:
	if blocked:
		focus_before_pause = focus_behavior_recursive
		popup_focus_before_pause = decision_popup.focus_behavior_recursive
		focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
		decision_popup.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	else:
		focus_behavior_recursive = focus_before_pause
		decision_popup.focus_behavior_recursive = popup_focus_before_pause

func relocalize_battle() -> void:
	localize_static_text()
	BattleText.refresh_tree(self)
	journal.refresh_locale()

func render(run: DungeonRun, retain_prepared_row: bool = false) -> void:
	navigation.before_render()
	journal.sync_battle(run.battle, run.phase in [Phase.ROLL_INTENT, Phase.PLAY], run.notices)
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
	mulligan_action.visible = run.phase == Phase.MULLIGAN
	BattleText.message(title, PHASE_LABELS[run.phase])
	show_dungeon_stack(run)
	render_notices(run)
	BattleText.message($Draw, "hud.draw")
	if run.battle == null:
		show_draw_stack(3)
		BattleText.clear($DrawStone, &"tooltip_text")
		show_discard_stack([])
	$EnemyHP.value = 0
	BattleText.clear($EnemyVital)
	BattleText.message($Foe, "hud.enemy")
	BattleText.clear($Foe, &"tooltip_text")
	enemy_phase_stone.hide()
	var ending := run.phase in [Phase.WON, Phase.LOST]
	var entering_ending := ending and not demo_ending.visible
	demo_ending.visible = ending
	$EndingShade.visible = ending
	intent_card.hide()
	enemy_statuses.hide()
	turn_forecast.hide()
	card_summary.hide()
	next_turn_preview.hide()
	hero_effects.hide()
	var oath := run.oath
	if oath.is_empty():
		oath = Registry.get_oath(Registry.get_player_archetype("oathbearer").get("starting_oath", ""))
	$Oath.visible = not oath.is_empty()
	if $Oath.visible:
		$Oath.show_localized_card(oath.id, ContentText.title.bind("oath", oath.id),
			Localization.text.bind("hud.oath_detail", {"block": int(oath.carry)}),
			-1, {"carry": oath.carry})
	$Portrait.texture = null
	position_message()
	if run.phase == Phase.START:
		update_hero(run)
		BattleText.clear(info)
		return
	if run.battle != null:
		display_battle(run)
		show_discard_stack(run.battle.deck.discard_pile)
	else:
		update_hero(run)
	match run.phase:
		Phase.ROLL_INTENT: BattleText.message(info, "hud.rolling")
		Phase.MULLIGAN, Phase.PLAY:
			display_hand(run)
			deck_motion.bind_return_targets(hand)
		Phase.ESCAPE, Phase.REWARD: BattleText.clear(info)
		Phase.EVENT:
			BattleText.bind(info, &"text", ContentText.title.bind("event", run.current_room().id))
		Phase.TARGET:
			BattleText.message(info, "hud.target_hint")
		Phase.WON, Phase.LOST:
			BattleText.clear(info)
			render_ending(run)
			if entering_ending:
				ending_menu.grab_focus()

func render_decisions(run: DungeonRun) -> void:
	set_battle_modal_open(decision_popup.covers(run))
	choice_panel.render(run)
	decision_popup.render(run)

func render_notices(run: DungeonRun) -> void:
	var records := run.notices
	if run.phase in [Phase.ROLL_INTENT, Phase.MULLIGAN]:
		records = records.filter(func(record: Dictionary) -> bool:
			return record.kind != "cleansing" or record.get("source") != "reward")
	if run.phase == Phase.MULLIGAN:
		records = records.filter(func(record: Dictionary) -> bool:
			return record.get("event_id") != "oath_hall")
	notice_stone.visible = not records.is_empty() and not decision_popup.visible
	BattleText.bind(notice, &"text", RunText.notices.bind(records.duplicate(true)))

func set_battle_modal_open(modal_open: bool) -> void:
	if modal_open:
		journal.panel.hide()
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED if modal_open else scene_mouse_behavior
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED if modal_open else scene_focus_behavior

func position_message() -> void:
	if not is_node_ready():
		return
	var minimum_y := 0.0
	if notice_stone.visible:
		minimum_y = notice_stone.position.y + notice_stone.size.y + 8.0
	var target_y := maxf(message_top, minimum_y)
	var shift := target_y - message_stone.position.y
	message_stone.position.y = target_y
	turn_hint_stone.position.y = turn_hint_top + target_y - message_top
	info.position.y += shift
	if enemy_phase_stone.visible:
		minimum_y = maxf(minimum_y, enemy_phase_stone.position.y + enemy_phase_stone.size.y + 8.0)
	journal.position_summary(minimum_y)
	turn_hint_stone.visible = arena.visible and info.visible
	message_stone.visible = info.visible and not turn_hint_stone.visible and not choice_panel.visible \
		and not decision_popup.reward_body.is_visible_in_tree() and not demo_ending.visible

func update_hero(run: DungeonRun) -> void:
	var metrics: Array[Dictionary] = []
	turn_number.visible = run.battle != null and run.battle.round_number > 0
	if turn_number.visible:
		BattleText.message(turn_number, "hud.round", {"turn": run.battle.round_number})
	hero_vitals.visible = run.hero != null
	if run.hero != null:
		hero_vitals.update_vitality(run.hero.hp, run.hero.hp_max)
		if run.battle != null:
			var energy := BattleStatusData.metric("energy", run.hero.energy, "status.hero_energy", {}, "", "hud.energy")
			energy.value_color = Color("#ead28a")
			metrics.append(energy)
		var blight := run.cards.count("corruption")
		metrics.append(BattleStatusData.metric("corruption", blight, "hud.blight", {"count": blight}, "", "card.corruption.name"))
		if run.battle != null:
			metrics.append(BattleStatusData.metric("block", run.hero.block, "status.hero_block", {}, "", "hud.block"))
	hero_statuses.render(metrics)

func enemy_portrait(id: String) -> Texture2D:
	var portrait: Texture2D = enemy_portrait_overrides.get(id)
	return portrait if portrait != null else CatacombArt.texture(id)

func display_battle(run: DungeonRun) -> void:
	var b := run.battle
	$Portrait.texture = enemy_portrait(b.enemy.id)
	BattleText.bind($Foe, &"text", ContentText.title.bind("enemy", b.enemy.id))
	enemy_phase_stone.visible = b.enemy.seal
	if enemy_phase_stone.visible:
		BattleText.bind($Foe, &"tooltip_text", ContentText.field.bind("enemy", b.enemy.id, "description"))
		BattleText.message(enemy_phase, "hud.enemy_phase_one" if b.seal else "hud.enemy_phase_two")
		BattleText.bind(enemy_phase, &"tooltip_text", RunText.lethal_passive_detail.bind(b.seal, b.enemy))
	$EnemyHP.max_value = b.enemy.hp
	$EnemyHP.value = b.hp
	BattleText.message($EnemyVital, "hud.enemy_vital", {"hp": b.hp, "max": int(b.enemy.hp), "block": b.block})
	var draw_count := b.deck.draw_pile.size()
	BattleText.message($DrawStone, "hud.draw_count", {"count": draw_count}, &"tooltip_text")
	show_draw_stack(draw_count)
	intent_card.visible = not b.intent.is_empty() and run.phase in [Phase.MULLIGAN, Phase.PLAY]
	if intent_card.visible:
		var art_id := intent_art_id(b)
		var base := b.intent.duplicate(true)
		var response := b.announced_response().duplicate(true)
		var whisper_blight := art_id in [INFECTED_WHISPER_ID, ROT_WAVE_ID]
		var displayed_blight := 0
		if whisper_blight:
			var blight_key := "corruption_on_hit" if art_id == ROT_WAVE_ID else "corruption_on_survival"
			displayed_blight = maxi(0, int(response[blight_key]) - int(b.ignore_corruption))
			if art_id == ROT_WAVE_ID:
				base.corruption_on_hit = displayed_blight
				response.corruption_on_hit = displayed_blight
		var detail := BattleEffectText.intent_detail.bind(run.face, base, response, b.enemy.seal, b.seal, b.prepared_bonus())
		if whisper_blight:
			if b.ignore_corruption:
				detail = BattleText.join.bind(detail, Localization.text.bind("status.whisper"))
			response = response.merged({"displayed_blight": displayed_blight})
		intent_card.show_localized_card(art_id, ContentText.intent.bind(b.enemy.id, b.intent_slot), detail, -1, response)
	var active_turn := not b.intent.is_empty() and run.phase in [Phase.MULLIGAN, Phase.PLAY, Phase.ESCAPE]
	var planning: bool = run.phase == Phase.PLAY and arena.enabled
	var forecast := BattlePreview.calculate(b, [], true) if planning else {}
	if b.hp > 0 and run.hero.hp > 0 and (active_turn or run.phase == Phase.ROLL_INTENT):
		show_battle_information(run, active_turn, forecast)
	else:
		update_hero(run)
		enemy_statuses.hide()
		turn_forecast.hide()
		card_summary.hide()
		next_turn_preview.hide()
		hero_effects.hide()

func show_battle_information(run: DungeonRun, active_turn: bool, forecast: Dictionary) -> void:
	var battle := run.battle
	for view in [hero_statuses, enemy_statuses, card_summary]:
		view.focus_mode = FOCUS_ALL if battle.observe_feedback else FOCUS_NONE
	update_hero(run)
	hero_effects.show()
	hero_effects.render(HeroEffects.rows(battle, forecast))
	enemy_statuses.render(BattleStatusData.enemy(battle, active_turn))
	render_planning_preview(battle, forecast)

func render_planning_preview(battle: DungeonBattle, forecast: Dictionary) -> void:
	card_summary.render(PreparedCards.rows(battle, forecast))
	turn_forecast.visible = card_summary.visible
	var next: Dictionary = forecast.get("next_turn", {})
	next_turn_preview.visible = not next.is_empty()
	if forecast.is_empty():
		return
	BattleText.bind(%CardSummary/Content/Row/Heading, &"text", PreparedCards.current_turn_text.bind(battle, forecast))
	arena.show_forecast(forecast.result.card_effects)
	if next_turn_preview.visible:
		BattleText.message(%NextTurnPreview/Content/Heading, "planning.next_turn")
		BattleText.bind(%NextTurnPreview/Content/Values, &"text", PreparedCards.next_turn_text.bind(next))

func intent_detail(face: int, intent: Dictionary, has_seal: bool, seal_ready: bool) -> String:
	return BattleEffectText.intent_detail(face, intent, intent, has_seal, seal_ready, {})

func intent_art_id(battle: DungeonBattle) -> String:
	if battle.intent_slot in [3, 4] and not battle.intent.has("art_id"):
		return "%s.intent.%s" % [battle.enemy.id, ContentText.INTENT_SLOTS[battle.intent_slot]]
	return battle.intent.get("art_id", battle.enemy.id)

func display_hand(run: DungeonRun) -> void:
	var deck := run.battle.deck
	var changing := run.phase == Phase.MULLIGAN
	BattleText.message(info, "hud.turn")
	for i in deck.hand.size():
		var c := Registry.get_card(deck.hand[i])
		var button := Card.instantiate() as Button
		hand.add_child(button)
		hand.place_card(button, i)
		var reason := ""
		if not changing:
			if c.card_type == "corruption":
				reason = "card.discard_only"
			elif not run.hero.can_pay_energy(c.cost):
				reason = "card.no_energy"
		button.show_localized_card(c.id, ContentText.title.bind("card", c.id), ContentText.field.bind("card", c.id, "description"), int(c.cost))
		button.disabled = not reason.is_empty()
		if button.disabled:
			button.get_node("Picture").modulate = Color(0.52,0.52,0.52)
			BattleText.bind(button, &"tooltip_text", BattleText.join.bind(BattleText.source_for(button, &"tooltip_text"), Localization.text.bind(reason)))
		if changing:
			button.toggle_mode = true
			button.toggled.connect(select_card.bind(i, button, run))
		else:
			button.drag_payload = {"source":arena, "index":i, "revision":run.revision, "scale":button.scale}
			button.pressed.connect(prepare_from_hand.bind(i, run.revision, button))
	if changing:
		mulligan_revision = run.revision
		update_mulligan(run)

func confirm_mulligan() -> void:
	if mulligan_confirm.is_visible_in_tree() and not mulligan_confirm.disabled:
		action.emit("keep", selected, mulligan_revision)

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
			rejected = "mulligan.limit"
	button.set_selection_highlight(index in selected)
	update_mulligan(run, rejected)

func update_mulligan(run: DungeonRun, hint := "") -> void:
	var battle := run.battle
	var preview := battle.mulligan_preview(selected)
	var cost := int(preview.cost)
	display_mulligan_prices(battle, cost)
	mulligan_confirm.disabled = not preview.reason.is_empty()
	update_mulligan_action(cost)
	if not preview.reason.is_empty():
		hint = preview.reason
	if not hint.is_empty():
		BattleText.message(info, hint)
		return
	if selected.is_empty():
		BattleText.bind(info, &"text", Localization.quantity.bind("hud.mulligan_hint", battle.mulligan_free, {"hp": battle.mulligan_hp_cost}))
		return
	var remaining := battle.mulligan_free - int(preview.free)
	var quota := Localization.text.bind("hud.mulligan_remaining", {"remaining": remaining, "total": battle.mulligan_free})
	var health := Localization.text.bind("hud.mulligan_hp", {"before": run.hero.hp, "after": run.hero.hp - cost})
	BattleText.bind(info, &"text", BattleText.join.bind(quota, health))

func update_mulligan_action(cost: int) -> void:
	var keep := selected.is_empty()
	mulligan_confirm.icon = battle_actions.end_turn_button.icon if keep else mulligan_replace_icon
	var key := "hud.keep"
	if not keep:
		key = "hud.replace" if cost > 0 else "hud.replace_free"
	var arguments := {"count": selected.size(), "cost": cost}
	BattleText.message(mulligan_caption, key, arguments)
	BattleText.bind(mulligan_confirm, &"accessibility_name",
		func() -> String: return Localization.text(key, arguments).replace("\n", " "))

func display_mulligan_prices(battle: DungeonBattle, total_cost: int) -> void:
	var prefix: Array[int] = []
	var previous_cost := 0
	for index in selected:
		prefix.append(index)
		var cost := int(battle.mulligan_preview(prefix).cost)
		hand.get_child(index).show_mulligan_price(cost - previous_cost)
		previous_cost = cost
	for index in hand.get_child_count():
		if index in selected:
			continue
		var next := battle.mulligan_preview(selected + [index])
		hand.get_child(index).show_mulligan_price(int(next.cost) - total_cost, next.reason == "mulligan.limit")

func show_draw_stack(count: int) -> void:
	$DrawIcon.visible = count > 0
	$DrawMiddle.visible = count > 1
	$DrawBottom.visible = count > 2

func show_discard_stack(ids: Array[String]) -> void:
	var top_first: Array[String] = ids.duplicate()
	top_first.reverse()
	for i in discard_cards.size():
		discard_cards[i].visible = i < top_first.size()
	BattleText.message($Discard, "hud.discard")
	BattleText.bind($Discard, &"tooltip_text", discard_names.bind(top_first))

func discard_names(ids: Array[String]) -> String:
	var names := PackedStringArray()
	for id in ids:
		names.append(ContentText.title("card", id))
	return "\n".join(names)

func show_dungeon_stack(run: DungeonRun) -> void:
	var entry := run.current_room()
	var remaining := run.route.size() - run.room
	if entry.is_empty():
		remaining = dungeon_backs.size()
	elif run.phase in [Phase.REWARD, Phase.WON]:
		remaining -= 1
	for i in dungeon_backs.size():
		dungeon_backs[i].visible = i < remaining
	BattleText.message($Dungeon, "hud.dungeon_stack")
	if not entry.is_empty():
		var name := ContentText.title.bind("event" if entry.kind == "event" else "enemy", entry.id)
		var room := Localization.text.bind("hud.room", {"room": run.room + 1, "total": run.route.size()})
		BattleText.bind($Dungeon, &"text", room)
		BattleText.bind($Dungeon, &"tooltip_text", BattleText.join.bind(name, room))
	else:
		BattleText.message($Dungeon, "hud.dungeon_hint", {}, &"tooltip_text")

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

func render_ending(run: DungeonRun) -> void:
	ending_revision = run.revision
	var won := run.phase == Phase.WON
	BattleText.message(ending_result, "phase.won" if won else "phase.lost")
	ending_heading.visible = won
	if won:
		BattleText.message(ending_heading, "ending.title")
		BattleText.message(ending_story, "ending.story")
	else:
		BattleText.message(ending_story, "ending.loss_progress", {"room": run.room + 1, "total": run.route.size()})
	BattleText.message(ending_menu, "ending.main_menu")

func return_from_ending() -> void:
	if demo_ending.is_visible_in_tree():
		action.emit("main_menu", null, ending_revision)

func show_exchange(run: DungeonRun, sword_swing := false, approach_cues: Dictionary[Callable, float] = {}) -> void:
	journal.clear_summary()
	BattleText.message(info, "hud.exchange")
	var origin: Vector2 = arena.get_global_transform().affine_inverse() * intent_card.global_position
	intent_card.hide()
	var battle := run.battle
	show_battle_information(run, true, {})
	arena.resolve_localized(intent_art_id(battle), ContentText.intent.bind(battle.enemy.id, battle.intent_slot),
		RunText.intent.bind(battle.intent.duplicate(true)), origin, battle.intent, sword_swing, approach_cues)

func show_turn_result(run: DungeonRun, finished_battle: DungeonBattle) -> void:
	var outcome := ""
	if finished_battle.hp == 0 and run.hero.hp > 0:
		outcome = "won"
	elif run.phase == Phase.LOST:
		outcome = "lost"
	journal.announce(finished_battle, outcome, run.hero.hp)
