extends Node

const CHAIN_LUNGE := 0
const WHISPER := 0
const DARK_RITUAL := 3
const CURSED_VOW := 4

@export var sword_cards: Array[String] = []
@export var sword_intent_art: Array[String] = []
@export_range(-24.0, 0.0, 0.5, "suffix:dB") var ending_ambience_reduction_db := -10.0

@onready var ambience: AudioStreamPlayer = $Ambience
@onready var sword_hit: AudioStreamPlayer = $SwordHit
@onready var shield_block: AudioStreamPlayer = $ShieldBlock
@onready var blight_gain: AudioStreamPlayer = $BlightGain
@onready var victory: AudioStreamPlayer = $Victory
@onready var defeat: AudioStreamPlayer = $Defeat
@onready var chain_lunge: AudioStreamPlayer = $ChainLunge
@onready var acolyte_curse: AudioStreamPlayer = $AcolyteCurse
@onready var whisper_attack: AudioStreamPlayer = $WhisperAttack
@onready var priest_ritual: AudioStreamPlayer = $PriestRitual
@onready var priest_seal: AudioStreamPlayer = $PriestSeal
@onready var heal: AudioStreamPlayer = $Heal
@onready var cleanse: AudioStreamPlayer = $Cleanse
@onready var ambience_volume_db := ambience.volume_db

var active := false
var presented_corruption := 0
var ending_played := false
var ambience_fade: Tween

func fade_in_ambience(seconds: float) -> void:
	ambience.volume_linear = 0.0
	ambience_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ambience_fade.tween_property(ambience, "volume_linear", db_to_linear(ambience_volume_db), seconds)

func activate(run: DungeonRun) -> void:
	if active:
		return
	active = true
	ambience.play()
	present(run)

func present(run: DungeonRun) -> void:
	if not active:
		return
	if run.corruption_added_outside_battle > presented_corruption:
		blight_gain.play()
	presented_corruption = run.corruption_added_outside_battle
	if not ending_played and run.phase in [DungeonRun.Phase.WON, DungeonRun.Phase.LOST]:
		ending_played = true
		if run.phase == DungeonRun.Phase.WON:
			if ambience_fade != null:
				ambience_fade.kill()
			ambience.volume_db = ambience_volume_db + ending_ambience_reduction_db
			victory.play()
		else:
			defeat.play()

func has_sword_swing(battle: DungeonBattle, intent_art: String) -> bool:
	return intent_art in sword_intent_art or battle.prepared.any(func(id: String) -> bool: return id in sword_cards)

func approach_cue(battle: DungeonBattle) -> Callable:
	if active and battle.enemy.id == "enemy_forgotten_slave" and battle.intent_slot == CHAIN_LUNGE:
		return chain_lunge.play
	return Callable()

func play_exchange(result: DungeonBattle.TurnResult, intent_art: String, enemy_id := "") -> void:
	if not active:
		return
	if result.hero_block_used > 0:
		shield_block.play()
	elif (result.hero_hp_lost > 0 and intent_art in sword_intent_art) or result.attacks.any(is_sword_hit):
		sword_hit.play()
	if enemy_id == "enemy_fallen_acolyte" and result.intent_slot == CURSED_VOW \
			and result.response.get("status") == "muscle_decay":
		acolyte_curse.play()
	if enemy_id == "enemy_bone_priest":
		if result.intent_slot == DARK_RITUAL and result.preparation_events.any(
				func(event: Dictionary) -> bool: return event.kind in ["created", "refreshed"]):
			priest_ritual.play()
		if result.seal_broken:
			priest_seal.play()
	if result.corruption_gained > 0:
		if enemy_id == "enemy_catacomb_whisper" and result.intent_slot == WHISPER:
			whisper_attack.play()
		else:
			play_blight_gain()

func play_blight_gain() -> void:
	blight_gain.play()

func play_choice_effects(healed: int, corruption_removed: int) -> void:
	if not active:
		return
	if healed > 0:
		heal.play()
	if corruption_removed > 0:
		cleanse.play()

func is_sword_hit(attack: Dictionary) -> bool:
	return int(attack.hp_lost) > 0 and not attack.immune and String(attack.id) in sword_cards

func restore_ambience() -> void:
	ambience.volume_db = ambience_volume_db
