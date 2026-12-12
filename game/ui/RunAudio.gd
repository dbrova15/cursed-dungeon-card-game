extends Node

@export var sword_cards: Array[String] = []
@export var sword_intent_art: Array[String] = []
@export_range(-24.0, 0.0, 0.5, "suffix:dB") var victory_ambience_reduction_db := -10.0

@onready var ambience: AudioStreamPlayer = $Ambience
@onready var sword_hit: AudioStreamPlayer = $SwordHit
@onready var shield_block: AudioStreamPlayer = $ShieldBlock
@onready var guard_growl: AudioStreamPlayer = $GuardGrowl
@onready var hound_growl: AudioStreamPlayer = $HoundGrowl
@onready var blight_gain: AudioStreamPlayer = $BlightGain
@onready var victory: AudioStreamPlayer = $Victory
@onready var ambience_volume_db := ambience.volume_db

var active := false
var presented_battle: DungeonBattle
var presented_corruption := 0
var victory_played := false

func activate(run: DungeonRun) -> void:
	if active:
		return
	active = true
	ambience.play()
	present(run)

func present(run: DungeonRun) -> void:
	if not active:
		return
	if presented_battle != run.battle:
		presented_battle = run.battle
		if presented_battle != null:
			match String(presented_battle.enemy.id):
				"enemy_rotting_guard": guard_growl.play()
				"enemy_bone_hound": hound_growl.play()
	if run.corruption_added_outside_battle > presented_corruption:
		blight_gain.play()
	presented_corruption = run.corruption_added_outside_battle
	if run.phase == DungeonRun.Phase.WON and not victory_played:
		victory_played = true
		ambience.volume_db = ambience_volume_db + victory_ambience_reduction_db
		victory.play()

func has_sword_swing(battle: DungeonBattle) -> bool:
	return is_sword_intent(battle) or battle.prepared.any(func(id: String) -> bool: return id in sword_cards)

func is_sword_intent(battle: DungeonBattle) -> bool:
	var action: Dictionary = battle.enemy.actions[battle.intent_slot]
	return String(action.get("art_id", "")) in sword_intent_art

func play_exchange(battle: DungeonBattle, result: DungeonBattle.TurnResult) -> void:
	if not active:
		return
	if result.hero_block_used > 0:
		shield_block.play()
	elif (result.hero_hp_lost > 0 and is_sword_intent(battle)) or result.attacks.any(is_sword_hit):
		sword_hit.play()
	if result.corruption_gained > 0:
		blight_gain.play()

func is_sword_hit(attack: Dictionary) -> bool:
	return int(attack.hp_lost) > 0 and not attack.immune and String(attack.id) in sword_cards

func restore_ambience() -> void:
	ambience.volume_db = ambience_volume_db
