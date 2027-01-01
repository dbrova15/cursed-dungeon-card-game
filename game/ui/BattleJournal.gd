extends Control

signal summary_changed

@export var button: Button
@export_range(0.3, 3.0) var float_seconds := 1.0

@onready var panel := $HistoryPanel
@onready var summary_timer: Timer = $SummaryTimer
@onready var floats: Control = $Floats
@onready var float_home_y := floats.position.y

var battle: DungeonBattle
var active_summary: DungeonBattle.TurnResult
var entry_cleansing: Array[Dictionary] = []
var last_outcome: Dictionary = {}
var float_animation: Tween
var history_round := 0

func _ready() -> void:
	localize_labels()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not get_tree().paused:
		refresh_locale()

func refresh_locale() -> void:
	localize_labels()
	if panel.visible and battle != null:
		update_history()

func localize_labels() -> void:
	panel.heading.text = Localization.text("journal.battle")
	panel.close.text = Localization.text("journal.close")

func sync_battle(current: DungeonBattle, show_summary: bool, notices: Array[Dictionary] = []) -> void:
	if current != battle:
		battle = current
		entry_cleansing.assign(notices.filter(func(record: Dictionary) -> bool:
			return record.kind == "cleansing" or record.get("event_id") == "temple"))
		last_outcome.clear()
		history_round = 0
		panel.hide()
		panel.reset()
		clear_summary()
		clear_floats()
	elif not show_summary:
		clear_summary()
	if current != null and panel.visible and current.round_number != history_round:
		update_history()
	button.visible = battle != null

func announce(current: DungeonBattle, outcome: String, hero_hp: int) -> void:
	sync_battle(current, true)
	var result := current.turn_history.back() as DungeonBattle.TurnResult
	if not outcome.is_empty():
		last_outcome = {"phase": outcome, "count": current.turn_history.size(), "hp": hero_hp}
	if panel.visible:
		update_history()
	active_summary = result
	summary_timer.start()
	summary_changed.emit()
	show_floats(result)

func turn_line(result: DungeonBattle.TurnResult) -> String:
	var line := RunText.journal_turn_summary(result)
	if result.hero_block_used > 0:
		line += " · " + Localization.text("journal.hero_blocked", {"count": result.hero_block_used})
	if result.enemy_block_used > 0:
		line += " · " + Localization.text("journal.enemy_blocked", {"count": result.enemy_block_used})
	return line

func clear_summary() -> void:
	summary_timer.stop()
	if active_summary != null:
		active_summary = null
		summary_changed.emit()

func clear_floats() -> void:
	if float_animation:
		float_animation.kill()
	floats.hide()

func show_floats(result: DungeonBattle.TurnResult) -> void:
	clear_floats()
	$Floats/Enemy.text = "−%d HP" % result.enemy_hp_lost if result.enemy_hp_lost > 0 else ""
	BattleText.bind($Floats/EnemyBlock, &"text", block_text.bind(result.enemy_block_used))
	$Floats/EnemyBlockGained.visible = result.enemy_block_gained > 0 and battle != null and battle.hp > 0
	BattleText.message($Floats/EnemyBlockGained, "journal.block_float", {"count": result.enemy_block_gained})
	$Floats/Hero.text = "−%d HP" % result.hero_hp_lost if result.hero_hp_lost > 0 else ""
	BattleText.bind($Floats/HeroBlock, &"text", block_text.bind(result.hero_block_used))
	floats.position.y = float_home_y
	floats.modulate.a = 1.0
	floats.show()
	float_animation = create_tween().set_parallel()
	float_animation.tween_property(floats, "position:y", float_home_y - 44.0, float_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	float_animation.tween_property(floats, "modulate:a", 0.0, float_seconds * 0.65).set_delay(float_seconds * 0.35)
	float_animation.finished.connect(floats.hide)

func block_text(absorbed: int) -> String:
	return Localization.text("journal.blocked", {"count": absorbed}) if absorbed > 0 else ""

func toggle_history() -> void:
	if panel.visible:
		var focused := get_viewport().gui_get_focus_owner()
		panel.hide()
		if is_instance_valid(focused) and panel.is_ancestor_of(focused):
			button.grab_focus()
	elif battle != null:
		panel.show()
		update_history()
		panel.close.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		toggle_history()

func update_history() -> void:
	history_round = battle.round_number
	panel.present(battle, entry_cleansing, last_outcome)
