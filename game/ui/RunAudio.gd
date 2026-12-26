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
@export_group("Мікс ривка кайданами")
@export_range(-24.0, 0.0, 0.5, "suffix:dB") var shield_bash_duck_db := -10.0
@export_range(0.0, 0.25, 0.005, "suffix:s") var shield_bash_duck_attack := 0.045
@export_range(0.0, 0.6, 0.01, "suffix:s") var shield_bash_duck_hold := 0.26
@export_range(0.0, 0.6, 0.01, "suffix:s") var shield_bash_duck_release := 0.16

@onready var ambience: AudioStreamPlayer = $Ambience
@onready var sword_hit: AudioStreamPlayer = $SwordHit
@onready var sword_hit_delay: Timer = $SwordHitDelay
@onready var shield_block: AudioStreamPlayer = $ShieldBlock
@onready var blight_gain: AudioStreamPlayer = $BlightGain
@onready var heal_blight_delay: Timer = $HealBlightDelay
@onready var victory: AudioStreamPlayer = $Victory
@onready var defeat: AudioStreamPlayer = $Defeat
@onready var chain_lunge: AudioStreamPlayer = $ChainLunge
@onready var acolyte_curse: AudioStreamPlayer = $AcolyteCurse
@onready var whisper_attack: AudioStreamPlayer = $WhisperAttack
@onready var priest_ritual: AudioStreamPlayer = $PriestRitual
@onready var priest_ritual_delay: Timer = $PriestRitualDelay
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
@onready var battle_victory_volume_db := battle_victory.volume_db
@onready var shield_bash_volume_db := shield_bash.volume_db

var active := false
var presented_corruption := 0
var ending_played := false
var presented_diary_room := ""
var diary_blight_pending := false
var presented_battle_reward_room := ""
var ambience_fade: Tween
var battle_victory_fade: Tween
var shield_bash_duck: Tween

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
	if run.interaction_key() != presented_battle_reward_room and (battle_victory.playing or battle_victory_fade != null):
		stop_battle_victory()
	if run.corruption_added_outside_battle > presented_corruption:
		blight_gain.play()
	presented_corruption = run.corruption_added_outside_battle
	present_diary(run)
	play_battle_victory(run)
	if not ending_played and run.phase in [DungeonRun.Phase.WON, DungeonRun.Phase.LOST]:
		ending_played = true
		priest_ritual_delay.stop()
		if run.phase == DungeonRun.Phase.WON:
			priest_ritual.stop()
			if ambience_fade != null:
				ambience_fade.kill()
			ambience.volume_db = ambience_volume_db + ending_ambience_reduction_db
			victory.play()
		else:
			defeat.play()

func play_battle_victory(run: DungeonRun) -> void:
	if battle_victory_due(run) and not acolyte_curse.playing:
		presented_battle_reward_room = run.interaction_key()
		battle_victory.play()

func wait_for_battle_victory(run: DungeonRun) -> void:
	# Звичайно репліка закінчується під час анімації скиду. Дочікуємося лише її залишку.
	while is_inside_tree() and battle_victory_due(run) and (acolyte_curse.playing or get_tree().paused):
		await get_tree().process_frame
	if is_inside_tree():
		play_battle_victory(run)

func battle_victory_due(run: DungeonRun) -> bool:
	return active and run.phase == DungeonRun.Phase.REWARD and run.reward_source == "battle" \
		and run.interaction_key() != presented_battle_reward_room

func fade_battle_victory(seconds: float) -> void:
	if not battle_victory.playing or battle_victory_fade != null:
		return
	battle_victory_fade = create_tween()
	battle_victory_fade.tween_property(battle_victory, "volume_linear", 0.0, seconds)
	battle_victory_fade.finished.connect(stop_battle_victory)

func stop_battle_victory() -> void:
	if battle_victory_fade != null:
		battle_victory_fade.kill()
		battle_victory_fade = null
	battle_victory.stop()
	battle_victory.volume_db = battle_victory_volume_db

func has_sword_swing(battle: DungeonBattle, intent_art: String) -> bool:
	return intent_art in sword_intent_art or battle.prepared.any(func(id: String) -> bool: return id in sword_cards)

func approach_cues(battle: DungeonBattle) -> Dictionary[Callable, float]:
	var cues: Dictionary[Callable, float] = {}
	if not active:
		return cues
	var uses_shield_bash := SHIELD_BASH_CARD in battle.prepared
	if uses_shield_bash:
		cues[play_shield_bash] = shield_bash_lead
	if battle.enemy.id == "enemy_forgotten_slave" and battle.intent_slot == CHAIN_LUNGE:
		cues[play_chain_lunge.bind(uses_shield_bash)] = chain_lunge_lead
	if battle.enemy.id == "enemy_bone_hound" and battle.intent_slot == DOUBLE_BITE:
		# Акцент укусу йде після вступного гарчання в записі.
		cues[double_bite.play.bind(double_bite_start)] = double_bite_lead
	return cues

func play_shield_bash() -> void:
	reset_shield_bash_level()
	shield_bash.play()

func play_chain_lunge(with_shield_bash: bool) -> void:
	chain_lunge.play()
	if not with_shield_bash or not shield_bash.playing:
		return
	shield_bash_duck = create_tween()
	shield_bash_duck.tween_property(shield_bash, "volume_db",
		shield_bash_volume_db + shield_bash_duck_db, shield_bash_duck_attack)
	shield_bash_duck.tween_interval(shield_bash_duck_hold)
	shield_bash_duck.tween_property(shield_bash, "volume_db", shield_bash_volume_db, shield_bash_duck_release)

func reset_shield_bash_level() -> void:
	if shield_bash_duck != null:
		shield_bash_duck.kill()
		shield_bash_duck = null
	shield_bash.volume_db = shield_bash_volume_db

func play_exchange(result: DungeonBattle.TurnResult, intent_art: String, enemy_id := "") -> void:
	if not active:
		return
	var hero_was_hit := result.hero_hp_lost > result.periodic_hero_hp
	var hero_blocked := result.hero_block_used > 0
	if hero_blocked:
		shield_block.play()
	if (hero_was_hit and intent_art in sword_intent_art) or result.attacks.any(is_sword_hit):
		if hero_blocked:
			sword_hit_delay.start()
		else:
			sword_hit.play()
	if hero_was_hit:
		hero_hurt.play()
	var interrupted := result.card_effects.any(func(report: Dictionary) -> bool: return report.get("disrupted", false))
	if interrupted:
		preparation_interrupt.play()
	if result.card_effects.any(func(report: Dictionary) -> bool: return report.id == VOW_CARD):
		vow.play()
	if enemy_id == "enemy_fallen_acolyte" and result.intent_slot == CURSED_VOW \
			and result.applied_intent_status == DungeonBattle.Statuses.MUSCLE_DECAY:
		acolyte_curse.play()
	if enemy_id == "enemy_bone_priest":
		play_priest_exchange(result, interrupted)
	if enemy_id == "enemy_catacomb_whisper" and result.intent_slot == WHISPER \
			and result.enemy_action_corruption_gained > 0:
		whisper_attack.play()
	elif result.corruption_gained > 0:
		play_blight_gain()

func play_priest_exchange(result: DungeonBattle.TurnResult, interrupted: bool) -> void:
	priest_ritual_delay.stop()
	if interrupted:
		priest_ritual.stop()
	if result.continues and result.intent_slot == DARK_RITUAL and result.preparation_events.any(
			func(event: Dictionary) -> bool: return event.kind in ["created", "refreshed"]):
		if interrupted:
			priest_ritual_delay.start()
		else:
			priest_ritual.play()
	if result.seal_broken:
		priest_seal.play()

func play_blight_gain() -> void:
	blight_gain.play()

func deactivate() -> void:
	active = false
	sword_hit_delay.stop()
	priest_ritual_delay.stop()
	heal_blight_delay.stop()
	diary_blight_pending = false
	reset_shield_bash_level()
	stop_battle_victory()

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
	elif presented_diary_room != run.interaction_key():
		presented_diary_room = run.interaction_key()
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

func play_choice_result(run: DungeonRun, reads_diary: bool, healed: bool, corruption_before: int) -> void:
	if not active:
		return
	if reads_diary:
		diary_read.play()
	if not (reads_diary or healed) or run.corruption_added_outside_battle <= corruption_before:
		return
	# Наслідок озвучить ця дія після першого звуку, тож оновлення HUD його не дублює.
	presented_corruption = run.corruption_added_outside_battle
	if reads_diary:
		diary_blight_pending = true
	else:
		heal_blight_delay.start()

func finish_diary_read() -> void:
	if diary_blight_pending:
		diary_blight_pending = false
		play_blight_gain()

func is_sword_hit(attack: Dictionary) -> bool:
	return int(attack.hp_lost) > 0 and not attack.immune and String(attack.id) in sword_cards

func restore_ambience() -> void:
	ambience.volume_db = ambience_volume_db
