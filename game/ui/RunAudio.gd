extends Node

const CHAIN_LUNGE := 0
const DOUBLE_BITE := 0
const WHISPER := 0
const DARK_RITUAL := 3
const CURSED_VOW := 4
const SHIELD_BASH_CARD := "lab_break_stance"
const VOW_CARD := "vow"
const DIARY_EVENT := "forgotten_diary"
const READ_DIARY := "read"

@export var sword_cards: Array[String] = []
@export var sword_intent_art: Array[String] = []
@export_range(-24.0, 0.0, 0.5, "suffix:dB") var ending_ambience_reduction_db := -10.0
@export_group("Синхронізація контакту")
@export_range(0.0, 1.0, 0.001, "suffix:s") var chain_lunge_lead := 0.214
@export_range(0.0, 1.0, 0.01, "suffix:s") var shield_bash_lead := 0.50
@export_range(0.0, 1.0, 0.01, "suffix:s") var double_bite_lead := 0.13
@export_range(0.0, 3.0, 0.01, "suffix:s") var double_bite_start := 1.27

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
@onready var hero_hurt: AudioStreamPlayer = $HeroHurt
@onready var shield_bash: AudioStreamPlayer = $ShieldBash
@onready var preparation_interrupt: AudioStreamPlayer = $PreparationInterrupt
@onready var double_bite: AudioStreamPlayer = $DoubleBite
@onready var vow: AudioStreamPlayer = $Vow
@onready var battle_victory: AudioStreamPlayer = $BattleVictory
@onready var diary_appear: AudioStreamPlayer = $DiaryAppear
@onready var diary_read: AudioStreamPlayer = $DiaryRead
@onready var ambience_volume_db := ambience.volume_db

var active := false
var presented_corruption := 0
var ending_played := false
var presented_diary_room := -1
var presented_battle_reward_room := -1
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
	present_diary(run)
	if run.phase == DungeonRun.Phase.REWARD and run.reward_source == "battle" \
			and run.room != presented_battle_reward_room:
		presented_battle_reward_room = run.room
		battle_victory.play()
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

func approach_cues(battle: DungeonBattle) -> Dictionary[Callable, float]:
	var cues: Dictionary[Callable, float] = {}
	if not active:
		return cues
	if battle.enemy.id == "enemy_forgotten_slave" and battle.intent_slot == CHAIN_LUNGE:
		cues[chain_lunge.play] = chain_lunge_lead
	if battle.enemy.id == "enemy_bone_hound" and battle.intent_slot == DOUBLE_BITE:
		# Акцент укусу йде після вступного гарчання в записі.
		cues[double_bite.play.bind(double_bite_start)] = double_bite_lead
	if SHIELD_BASH_CARD in battle.prepared:
		cues[shield_bash.play] = shield_bash_lead
	return cues

func play_exchange(result: DungeonBattle.TurnResult, intent_art: String, enemy_id := "") -> void:
	if not active:
		return
	if result.hero_block_used > 0:
		shield_block.play()
	elif (result.hero_hp_lost > 0 and intent_art in sword_intent_art) or result.attacks.any(is_sword_hit):
		sword_hit.play()
	if result.hero_hp_lost > result.periodic_hero_hp:
		hero_hurt.play()
	if result.card_effects.any(func(report: Dictionary) -> bool: return report.get("disrupted", false)):
		preparation_interrupt.play()
	if result.card_effects.any(func(report: Dictionary) -> bool: return report.id == VOW_CARD):
		vow.play()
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

func present_diary(run: DungeonRun) -> void:
	if not is_diary_event(run):
		diary_appear.stop()
	elif presented_diary_room != run.room:
		presented_diary_room = run.room
		diary_appear.play()

func reads_diary(run: DungeonRun, key: String, choice: Variant) -> bool:
	if not is_diary_event(run):
		return false
	if key == "confirm_event":
		return run.needs_forced_event_confirmation() \
			and run.forced_event_preview(Registry.get_event(DIARY_EVENT)).choice_id == READ_DIARY
	return key == "event" and choice is String and choice == READ_DIARY

func is_diary_event(run: DungeonRun) -> bool:
	return run.phase == DungeonRun.Phase.EVENT and run.current_room().get("id") == DIARY_EVENT

func play_diary_read() -> void:
	if active:
		diary_read.play()

func is_sword_hit(attack: Dictionary) -> bool:
	return int(attack.hp_lost) > 0 and not attack.immune and String(attack.id) in sword_cards

func restore_ambience() -> void:
	ambience.volume_db = ambience_volume_db
