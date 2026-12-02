extends Node2D

var run := DungeonRun.new()
var displayed_roll := -1
var resolving := false
@onready var hud := $Interface/HUD

func _ready() -> void:
	refresh()

func _on_action(key: String, value: Variant, version: int) -> void:
	if resolving or version != run.revision:
		return
	if key == "card" and value is int and hud.deck_motion.is_returning(value):
		return
	var leaves_planning := key == "end" or (key == "escape" and run.can_escape())
	if run.phase == DungeonRun.Phase.PLAY and leaves_planning and not hud.deck_motion.active_returns.is_empty():
		resolving = true
		await hud.deck_motion.returns_finished
		resolving = false
	if key == "start" and value is String and run.phase in [DungeonRun.Phase.START,DungeonRun.Phase.WON,DungeonRun.Phase.LOST]:
		if not run.start(randi(), value):
			return
	elif key == "end" and run.phase == DungeonRun.Phase.PLAY:
		await finish_exchange(version)
		return
	elif key == "keep" and run.phase == DungeonRun.Phase.MULLIGAN and value is Array:
		await replace_hand(value, version)
		return
	elif key == "undo" and run.phase == DungeonRun.Phase.PLAY and value is int:
		return_card(value, version)
		return
	else:
		run.command(key,value,version)
		if run.revision == version:
			return
		if key == "card":
			hud.hand_card_played(value)
	refresh()

func _on_landed(token: int) -> void:
	if token != run.roll_id:
		return
	if run.phase != DungeonRun.Phase.ROLL_INTENT:
		return
	var first := run.battle.deck.hand.size()
	var available := run.battle.deck.draw_pile.size()
	run.finish_roll(token)
	resolving = true
	refresh()
	await hud.deal_hand(first, available)
	resolving = false

func replace_hand(indices: Array, version: int) -> void:
	var kept := run.battle.deck.hand.size() - indices.size()
	var available := run.battle.deck.draw_pile.size()
	run.command("keep", indices, version)
	if run.revision == version:
		return
	resolving = true
	var discard: Tween = hud.discard_hand(indices)
	if discard:
		await discard.finished
	refresh()
	await hud.deal_hand(kept, available)
	resolving = false

func return_card(index: int, version: int) -> void:
	run.command("undo", index, version)
	if run.revision == version:
		return
	hud.return_to_hand(index, run)

func finish_exchange(version: int) -> void:
	resolving = true
	var finished_battle := run.battle
	hud.show_exchange(run)
	await hud.arena.contact
	run.command("end", null, version)
	var discard: Tween = hud.discard_hand()
	if run.battle == finished_battle:
		hud.display_battle(run)
	hud.get_node("Vital").text = "HP\n%d/%d" % [run.hero.hp, run.hero.hp_max]
	hud.get_node("Blight").text = "Скверна · %d" % run.cards.count("corruption")
	hud.show_turn_result(run, finished_battle)
	await hud.arena.settled
	if discard and discard.is_running():
		await discard.finished
	resolving = false
	refresh()

func refresh() -> void:
	$Interface/HUD.render(run)
	if run.phase == DungeonRun.Phase.ROLL_INTENT and displayed_roll != run.roll_id:
		displayed_roll = run.roll_id
		$Board.roll(run.face,run.roll_id)
