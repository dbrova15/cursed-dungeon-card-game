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
	if key == "start" and GameRoot.ready_to_play and run.phase in [DungeonRun.Phase.START,DungeonRun.Phase.WON,DungeonRun.Phase.LOST]:
		run.revision += 1
		run.start(randi())
	elif key == "end" and run.phase == DungeonRun.Phase.PLAY:
		resolving = true
		hud.show_exchange(run)
		await hud.arena.contact
		run.command(key, value, version)
		hud.display_battle(run)
		hud.get_node("Vital").text = "HP\n%d/%d" % [run.hero.hp, run.hero.hp_max]
		hud.get_node("Blight").text = "Скверна · %d" % run.cards.count("corruption")
		hud.show_turn_result(run)
		await hud.arena.settled
		resolving = false
	else:
		run.command(key,value,version)
		if run.revision == version:
			return
	refresh()

func _on_landed(token: int) -> void:
	run.finish_roll(token)
	refresh()

func refresh() -> void:
	$Interface/HUD.render(run)
	if run.phase in [DungeonRun.Phase.ROLL_ROOM,DungeonRun.Phase.ROLL_INTENT] and displayed_roll != run.roll_id:
		displayed_roll = run.roll_id
		$Board.roll(run.face,run.roll_id)
