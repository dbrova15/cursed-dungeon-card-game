extends PanelContainer

@export var entrance_art: Texture2D
@export var cleared_room_art: Texture2D

@onready var illustration: TextureRect = $Stack/Illustration
@onready var title: Label = $Stack/Title

func present(run: DungeonRun) -> void:
	visible = run.phase == DungeonRun.Phase.EXPLORATION and run.maze != null
	if not visible:
		return
	var room := run.maze.room()
	# Повторна зустріч і бій усередині події не змінюють саме місце.
	var event_id: String = room.interaction.get("event_id", "")
	var enemy_id: String = room.interaction.get("enemy_id", "")
	if not event_id.is_empty():
		var event := Registry.get_event(event_id)
		illustration.texture = CatacombArt.texture(event.get("art_id", event_id))
		BattleText.bind(title, &"text", ContentText.title.bind("event", event_id))
	elif not enemy_id.is_empty():
		illustration.texture = cleared_room_art
		BattleText.bind(title, &"text", ContentText.title.bind("enemy", enemy_id))
	else:
		illustration.texture = entrance_art if room.kind == DungeonRun.MazeLevel.ENTRANCE else cleared_room_art
		BattleText.message(title, "maze.room." + room.kind)
