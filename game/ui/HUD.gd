extends Control

signal action(key: String, value: Variant, version: int)
const PreparedCards := preload("res://game/ui/PreparedCardsData.gd")
const HeroEffects := preload("res://game/ui/HeroEffectsData.gd")
const RotWave := preload("res://game/ui/RotWaveEffects.gd")
const EnemySequence := preload("res://game/ui/EnemySequenceEffects.gd")
const TutorialGuide := preload("res://game/ui/TutorialGuide.gd")
const PopupTextFit := preload("res://game/ui/PopupTextFit.gd")
const Card := preload("res://game/ui/CardView.tscn")
const INFECTED_WHISPER_ID := "enemy_catacomb_whisper_infected_whisper"
const ROT_WAVE_ID := "enemy_catacomb_whisper_rot_wave"
const Phase := DungeonRun.Phase
const PHASE_LABELS := [
	"menu.title", "phase.intent", "phase.mulligan", "phase.play", "phase.escape",
	"phase.reward", "phase.event", "phase.target", "phase.won", "phase.lost", "menu.tutorial",
	"maze.phase.explore", "maze.phase.reveal"
]

@export var enemy_portrait_overrides: Dictionary[String, Texture2D]
@export var mulligan_replace_icon: Texture2D
@export_range(280, 600, 1, "suffix:px") var tutorial_ending_width := 470.0
@export_range(0, 8, 1, "suffix:px") var wrapped_enemy_name_lift := 0.0

@onready var enemy_phase_stone: PanelContainer = $EnemyPhaseStone
@onready var enemy_phase: Label = $EnemyPhaseStone/EnemyPhase
@onready var enemy_name: Label = $Foe
@onready var enemy_name_base_y := enemy_name.position.y
@onready var demo_ending: PanelContainer = $EndingCenter/DemoEnding
@onready var ending_default_size := demo_ending.custom_minimum_size
@onready var ending_result: Label = $EndingCenter/DemoEnding/Insets/Text/Result
@onready var ending_heading: Label = $EndingCenter/DemoEnding/Insets/Text/Heading
@onready var ending_story: Label = $EndingCenter/DemoEnding/Insets/Text/Story
@onready var ending_menu: Button = $EndingCenter/DemoEnding/Insets/Text/MainMenu
@onready var ending_start: Button = %StartGame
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
@onready var message_stone: Panel = $MessageStone
@onready var info: Label = $MessageStone/Info
@onready var tutorial_spotlight: TutorialSpotlight = $TutorialLayer/Spotlight
@onready var tutorial_message: TutorialHintPanel = $TutorialLayer/Hint
@onready var tutorial_intent_hint: TutorialHintPanel = $TutorialLayer/IntentHint
@onready var tutorial_hand_hint: TutorialHintPanel = $TutorialLayer/HandHint
@onready var tutorial_end_turn_hint: TutorialHintPanel = $TutorialLayer/EndTurnHint
@onready var arena_notice_timer: Timer = $ArenaNoticeTimer
@onready var pause_slot: Control = $TopStrip/Content/PauseSlot
@onready var title: Label = $TopStrip/Content/PhaseStone/Title
@onready var turn_number: Label = $TopStrip/Content/PhaseStone/Round
@onready var intent_card := $Intent
@onready var journal := $BattleJournal
@onready var deck_motion := $DeckMotion
@onready var maze_side_slots := $MazeSideSlots
@onready var dungeon_backs: Array[TextureRect] = [$DungeonBackIcon, $DungeonBackMiddle, $DungeonBackBottom]
@onready var discard_cards: Array[TextureRect] = [$DiscardIcon, $DiscardMiddle, $DiscardBottom]
@onready var arena := $ArenaPlay
@onready var tutorial_effects := $ArenaPlay/TutorialCombatEffects
@onready var guardian_reference := $ArenaPlay/GuardianReferenceEffects
@onready var rot_wave_effects := $ArenaPlay/RotWaveEffects
@onready var enemy_sequence_effects := $ArenaPlay/EnemySequenceEffects
@onready var battle_conclusion_effects := $BattleConclusionEffects
@onready var guardian_oath_effects := $GuardianOathEffects
@onready var hero_vitals: HeroVitals = $HeroVitals
@onready var navigation := $RunFocus
@onready var hero_statuses := $TopStrip/Content/HeroStatuses
@onready var enemy_statuses := $EnemyStatuses
@onready var turn_forecast: PanelContainer = $TurnForecast
@onready var card_summary := %CardSummary
@onready var next_turn_preview: Control = %NextTurnPreview
@onready var hero_effects := $TopStrip/Content/HeroEffects
var phase_message: Callable
var tutorial_hint: StringName
var tutorial_coaching_deferred := false
var tutorial_card: Control
var in_tutorial := false
var no_rewards_seen := false
var arena_message_blocked := false
var selected: Array[int] = []
var mulligan_revision := 0
var ending_revision := 0
var ending_action := "main_menu"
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
		tutorial_spotlight.dismiss()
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
	if in_tutorial and demo_ending.visible:
		PopupTextFit.fit(ending_story, tutorial_ending_width)
	update_enemy_name_position()
	journal.refresh_locale()

func render(run: DungeonRun, retain_prepared_row := false, defer_coaching := false) -> void:
	phase_message = Callable()
	tutorial_hint = &""
	tutorial_card = null
	in_tutorial = run is TutorialRun
	tutorial_coaching_deferred = defer_coaching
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
	if not arena.visible:
		guardian_reference.clear()
	render_decisions(run)
	battle_actions.render(run)
	mulligan_action.visible = run.phase == Phase.MULLIGAN
	BattleText.message(title, PHASE_LABELS[run.phase])
	show_dungeon_stack(run)
	BattleText.message($Draw, "hud.draw")
	if run.battle == null:
		show_draw_stack(3)
		BattleText.clear($DrawStone, &"tooltip_text")
		show_discard_stack([])
	$MazeRoomPanel.present(run)
	var show_enemy := run.maze == null or run.battle != null
	for part in [$EnemyNiche, $Portrait, $EnemyArchivolt, $Foe, $HealthFrame, $EnemyHP, $EnemyVital]:
		part.visible = show_enemy
	$EnemyHP.value = 0
	BattleText.clear($EnemyVital)
	BattleText.message(enemy_name, "hud.enemy")
	enemy_name.position.y = enemy_name_base_y
	BattleText.clear(enemy_name, &"tooltip_text")
	enemy_phase_stone.hide()
	var ending := run.phase in [Phase.WON, Phase.LOST, Phase.TUTORIAL_CONTINUE]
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
	if run.battle != null:
		display_battle(run)
		show_discard_stack(run.battle.deck.discard_pile)
	else:
		guardian_oath_effects.reset()
		update_hero(run)
	match run.phase:
		Phase.ROOM_REVEAL:
			if run.maze.is_revisiting():
				phase_message = Localization.text.bind("maze.revisit_checking")
		Phase.ROLL_INTENT:
			phase_message = Localization.text.bind("hud.rolling")
		Phase.MULLIGAN, Phase.PLAY:
			display_hand(run)
			deck_motion.bind_return_targets(hand)
		Phase.WON, Phase.LOST, Phase.TUTORIAL_CONTINUE:
			render_ending(run)
			if entering_ending and not run is TutorialRun:
				ending_menu.grab_focus()
	sync_arena_notice(run)
	if run is TutorialRun:
		TutorialGuide.spotlight(self, run, tutorial_hint, tutorial_card)
	else:
		tutorial_spotlight.present(&"")
	refresh_arena_message()

func render_decisions(run: DungeonRun) -> void:
	set_battle_modal_open(decision_popup.covers(run))
	choice_panel.render(run)
	decision_popup.render(run)

func sync_arena_notice(run: DungeonRun) -> void:
	var no_rewards := run.notices.any(func(record: Dictionary) -> bool:
		return record.kind == "no_rewards")
	if no_rewards and not no_rewards_seen:
		arena_notice_timer.start()
	elif not no_rewards:
		arena_notice_timer.stop()
	no_rewards_seen = no_rewards

func set_battle_modal_open(modal_open: bool) -> void:
	mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED if modal_open else scene_mouse_behavior
	focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED if modal_open else scene_focus_behavior
	arena_message_blocked = modal_open
	arena_notice_timer.paused = modal_open
	if modal_open:
		journal.panel.hide()
		refresh_arena_message()

func refresh_arena_message() -> void:
	var source := phase_message
	if journal.active_summary != null:
		source = journal.turn_line.bind(journal.active_summary)
	elif not arena_notice_timer.is_stopped():
		source = Localization.text.bind("notice.no_rewards")
	var arena_message_visible: bool = source.is_valid() and not arena_message_blocked \
		and not tutorial_coaching_deferred and not choice_panel.visible and not decision_popup.visible and not demo_ending.visible
	var lesson_on_arena := in_tutorial and arena_message_visible and source == phase_message
	var split_lesson := lesson_on_arena and tutorial_hint == &"tutorial.guard" and tutorial_card != null
	tutorial_intent_hint.present(Localization.text.bind("tutorial.guard_intent") if split_lesson else Callable())
	tutorial_hand_hint.present(source if split_lesson else Callable())
	var end_turn_lesson := lesson_on_arena and TutorialGuide.is_end_turn_hint(tutorial_hint)
	tutorial_end_turn_hint.present(source if end_turn_lesson else Callable(),
		battle_actions.end_turn_button.icon, tutorial_hint == &"tutorial.resolve_vow")
	tutorial_message.present(source if lesson_on_arena and not split_lesson and not end_turn_lesson else Callable())
	message_stone.visible = arena_message_visible and not lesson_on_arena
	if message_stone.visible:
		BattleText.bind(info, &"text", source)
	else:
		BattleText.clear(info)
	tutorial_spotlight.set_hint_visible(lesson_on_arena)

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

func update_enemy_name_position() -> void:
	var lift := wrapped_enemy_name_lift if enemy_name.get_line_count() > 1 else 0.0
	enemy_name.position.y = enemy_name_base_y - lift

func display_battle(run: DungeonRun) -> void:
	var b := run.battle
	$Portrait.texture = enemy_portrait(b.enemy.id)
	BattleText.bind(enemy_name, &"text", ContentText.title.bind("enemy", b.enemy.id))
	update_enemy_name_position()
	enemy_phase_stone.visible = b.enemy.seal
	if enemy_phase_stone.visible:
		BattleText.bind(enemy_name, &"tooltip_text", ContentText.field.bind("enemy", b.enemy.id, "description"))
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
	if planning:
		tutorial_effects.draw_vow = not guardian_reference.enabled
		tutorial_effects.preview(run, forecast.result)
		if run is TutorialRun and run.is_last_exchange():
			forecast.next_turn = {}
		guardian_reference.present(run, forecast)
	if b.hp > 0 and run.hero.hp > 0 and (active_turn or run.phase == Phase.ROLL_INTENT):
		show_battle_information(run, active_turn, forecast)
	else:
		update_hero(run)
		enemy_statuses.hide()
		turn_forecast.hide()
		card_summary.hide()
		next_turn_preview.hide()
		hero_effects.hide()
	guardian_oath_effects.present(run, forecast)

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

func display_hand(run: DungeonRun, preview := false) -> void:
	var deck := run.battle.deck
	var changing := run.phase == Phase.MULLIGAN
	phase_message = Localization.text.bind("hud.turn")
	var coached_index := -1
	if run is TutorialRun and not preview and not tutorial_coaching_deferred:
		if changing:
			if run.lessons.coach(&"tutorial.opening"):
				tutorial_hint = &"tutorial.opening"
		else:
			var step := TutorialGuide.hand_step(run)
			var key := StringName(step[0]) if not step.is_empty() else &""
			if run.lessons.coach(key):
				tutorial_hint = key
				phase_message = Localization.text.bind(step[0])
				if step.size() > 1:
					coached_index = deck.hand.find(step[1])
	for i in deck.hand.size():
		var c := Registry.get_card(deck.hand[i])
		var button := Card.instantiate() as Button
		hand.add_child(button)
		hand.place_card(button, i)
		button.show_localized_card(c.id, ContentText.title.bind("card", c.id), ContentText.field.bind("card", c.id, "description"), int(c.cost))
		if preview:
			button.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.focus_mode = Control.FOCUS_NONE
			continue
		var reason := ""
		if not changing:
			if c.card_type == "corruption":
				reason = "card.discard_only"
			elif not run.hero.can_pay_energy(c.cost):
				reason = "card.no_energy"
		button.disabled = not reason.is_empty()
		if button.disabled:
			button.get_node("Picture").modulate = Color(0.52,0.52,0.52)
			BattleText.bind(button, &"tooltip_text", BattleText.join.bind(BattleText.source_for(button, &"tooltip_text"), Localization.text.bind(reason)))
		if changing:
			button.toggle_mode = true
			button.toggled.connect(select_card.bind(i, button, run))
		else:
			button.drag_payload = {"source":arena, "index":i, "revision":run.revision, "scale":button.scale}
			if i == coached_index:
				tutorial_card = button
				button.show_reward_highlight()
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
	arena_notice_timer.stop()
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
		phase_message = Localization.text.bind(hint)
	elif selected.is_empty():
		var key := "tutorial.opening" if tutorial_hint == &"tutorial.opening" else "hud.mulligan_hint"
		phase_message = Localization.quantity.bind(key, battle.mulligan_free, {"hp": battle.mulligan_hp_cost})
	else:
		var remaining := battle.mulligan_free - int(preview.free)
		var quota := Localization.text.bind("hud.mulligan_remaining", {"remaining": remaining, "total": battle.mulligan_free})
		var health := Localization.text.bind("hud.mulligan_hp", {"before": run.hero.hp, "after": run.hero.hp - cost})
		phase_message = BattleText.join.bind(quota, health)
	refresh_arena_message()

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
	$DungeonStone.visible = run.maze == null
	$Dungeon.visible = run.maze == null
	if run.maze != null:
		for back in dungeon_backs:
			back.hide()
		return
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
	ending_action = "main_menu"
	ending_story.show()
	ending_start.hide()
	var lesson_ending := run.phase == Phase.TUTORIAL_CONTINUE and run is TutorialRun
	demo_ending.custom_minimum_size = Vector2.ZERO if lesson_ending else ending_default_size
	ending_story.custom_maximum_size.x = tutorial_ending_width if lesson_ending else -1.0
	if lesson_ending:
		var complete: bool = run.is_complete()
		ending_heading.hide()
		if not complete and run.loss_result != null:
			ending_action = "tutorial_retry"
			BattleText.message(ending_result, "phase.lost")
			BattleText.bind(ending_story, &"text", TutorialGuide.loss_text.bind(run.loss_result, run.battle.enemy.id))
			BattleText.message(ending_menu, "tutorial.retry_battle")
			PopupTextFit.fit(ending_story, tutorial_ending_width)
			return
		BattleText.message(ending_result, TutorialGuide.summary_title(run))
		BattleText.bind(ending_story, &"text", TutorialGuide.summary_text(run))
		BattleText.message(ending_menu, "ending.main_menu")
		BattleText.message(ending_start, "tutorial.start_game")
		ending_start.visible = complete
		PopupTextFit.fit(ending_story, tutorial_ending_width)
		return
	ending_story.custom_minimum_size.x = 0.0
	var won := run.phase == Phase.WON
	BattleText.message(ending_result, "phase.won" if won else "phase.lost")
	ending_heading.visible = won
	if won:
		BattleText.message(ending_heading, "ending.title")
		BattleText.message(ending_story, "ending.story")
	elif run.maze != null:
		BattleText.message(ending_story, "maze.loss_progress", {"visited": run.maze.visited_count, "resolved": run.maze.resolved_count})
	else:
		BattleText.message(ending_story, "ending.loss_progress", {"room": run.room + 1, "total": run.route.size()})
	BattleText.message(ending_menu, "ending.main_menu")

func return_from_ending() -> void:
	if demo_ending.is_visible_in_tree():
		action.emit(ending_action, null, ending_revision)

func start_from_ending() -> void:
	if ending_start.is_visible_in_tree():
		action.emit("tutorial_start_game", null, ending_revision)

func show_exchange(run: DungeonRun, sword_swing := false, approach_cues: Dictionary[Callable, float] = {}) -> void:
	tutorial_spotlight.present(&"")
	phase_message = Localization.text.bind("hud.exchange")
	journal.clear_summary()
	refresh_arena_message()
	var origin: Vector2 = arena.get_global_transform().affine_inverse() * intent_card.global_position
	intent_card.hide()
	var battle := run.battle
	var art_id := intent_art_id(battle)
	show_battle_information(run, true, {})
	tutorial_effects.draw_contact = not guardian_reference.enabled
	guardian_oath_effects.draw_contact = not guardian_reference.enabled
	tutorial_effects.prepare_contact(approach_cues)
	guardian_oath_effects.prepare_contact(approach_cues)
	var wave: bool = rot_wave_effects.enabled and RotWave.handles(battle.enemy.id, battle.intent_slot)
	var sequence: bool = enemy_sequence_effects.enabled and EnemySequence.handles(battle.enemy.id, battle.intent_slot)
	guardian_reference.prepare_contact(run, approach_cues, wave or sequence, wave)
	rot_wave_effects.prepare_contact(run, approach_cues)
	enemy_sequence_effects.prepare_contact(run, approach_cues)
	arena.resolve_localized(art_id, ContentText.intent.bind(battle.enemy.id, battle.intent_slot),
		RunText.intent.bind(battle.intent.duplicate(true)), origin, battle.intent, sword_swing, approach_cues)

func show_turn_result(run: DungeonRun, finished_battle: DungeonBattle) -> void:
	var outcome := ""
	if finished_battle.hp == 0 and run.hero.hp > 0:
		outcome = "won"
	elif run.phase == Phase.LOST:
		outcome = "lost"
	journal.announce(finished_battle, outcome, run.hero.hp)
	tutorial_effects.play_contact(journal.active_summary)
	guardian_reference.play_contact(run, finished_battle, journal.active_summary)
	guardian_oath_effects.play_contact(run, finished_battle, journal.active_summary)
	rot_wave_effects.play_contact(finished_battle, journal.active_summary)
	enemy_sequence_effects.play_contact(finished_battle, journal.active_summary)
	battle_conclusion_effects.play_contact(run, finished_battle, journal.active_summary)
