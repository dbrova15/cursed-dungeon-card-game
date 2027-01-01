extends Resource

const Motion := preload("res://game/ui/combat_vfx/BattleMotion.gd")

@export var cards: Dictionary[String, Motion] = {}
@export var enemies: Dictionary[String, Array] = {}

func enemy_motion(enemy_id: String, slot: int) -> Motion:
	var family: Array = enemies.get(enemy_id, [])
	return family[slot] as Motion if slot >= 0 and slot < family.size() else null
