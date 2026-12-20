extends Control

@export var info_label: Label
@export var button: Button
@export_range(0.3, 3.0) var float_seconds := 1.0

@onready var panel: PanelContainer = $HistoryPanel
@onready var heading: Label = $HistoryPanel/Column/Header/Heading
@onready var history: RichTextLabel = $HistoryPanel/Column/History
@onready var summary_frame: Panel = $SummaryStone
@onready var summary_top := summary_frame.position.y
@onready var summary: Label = $SummaryStone/Summary
@onready var summary_timer: Timer = $SummaryTimer
@onready var floats: Control = $Floats
@onready var float_home_y := floats.position.y

var battle: DungeonBattle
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
	heading.text = Localization.text("journal.battle")
	$HistoryPanel/Column/Header/Close.text = Localization.text("journal.close")

func sync_battle(current: DungeonBattle, show_summary: bool, notices: Array[Dictionary] = []) -> void:
	if current != battle:
		battle = current
		entry_cleansing.assign(notices.filter(func(record: Dictionary) -> bool:
			return record.kind == "cleansing" or record.get("event_id") == "temple"))
		last_outcome.clear()
		history_round = 0
		panel.hide()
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
	BattleText.bind(summary, &"text", turn_line.bind(result))
	info_label.hide()
	summary_frame.show()
	summary_timer.start()
	show_floats(result)

func turn_line(result: DungeonBattle.TurnResult) -> String:
	var line := Localization.text("journal.turn", {
		"turn": result.number, "enemy": hp_change(result.enemy_hp_lost), "hero": hp_change(result.hero_hp_lost),
	})
	if result.hero_block_used > 0:
		line += " · " + Localization.text("journal.hero_blocked", {"count": result.hero_block_used})
	if result.enemy_block_used > 0:
		line += " · " + Localization.text("journal.enemy_blocked", {"count": result.enemy_block_used})
	return line

func hp_change(lost: int) -> String:
	return "−%d" % lost if lost > 0 else "0"

func position_summary(minimum_y: float) -> void:
	summary_frame.position.y = maxf(summary_top, minimum_y)

func clear_summary() -> void:
	summary_timer.stop()
	summary_frame.hide()
	info_label.show()

func clear_floats() -> void:
	if float_animation:
		float_animation.kill()
	floats.hide()

func show_floats(result: DungeonBattle.TurnResult) -> void:
	clear_floats()
	$Floats/Enemy.text = "−%d HP" % result.enemy_hp_lost if result.enemy_hp_lost > 0 else ""
	BattleText.bind($Floats/EnemyBlock, &"text", block_text.bind(result.enemy_block_used))
	$Floats/EnemyBlockGained.visible = result.enemy_block_gained > 0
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
		$HistoryPanel/Column/Header/Close.grab_focus()

func scroll_from_close(event: InputEvent) -> void:
	var step := 0.0
	if event.is_action_pressed("ui_up", true, true):
		step = -1.0
	elif event.is_action_pressed("ui_down", true, true):
		step = 1.0
	else:
		return
	var scrollbar: VScrollBar = history.get_v_scroll_bar()
	scrollbar.value += step * history.get_theme_font_size("normal_font_size")
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		toggle_history()

func update_history() -> void:
	history_round = battle.round_number
	heading.text = ContentText.title("enemy", battle.enemy.id)
	var lines: PackedStringArray = []
	if not entry_cleansing.is_empty():
		lines.append(RunText.notices(entry_cleansing))
		lines.append("")
	var is_boss: bool = battle.enemy.get("boss", false)
	for result in battle.turn_history:
		lines.append(turn_line(result))
		lines.append_array(RunText.turn_start_effects(result.start_effects, result.number, battle.modifier_sources, result.continues))
		lines.append(Localization.text("journal.enemy_action", {
			"enemy": ContentText.title("enemy", battle.enemy.id),
			"action": ContentText.intent(battle.enemy.id, result.intent_slot),
		}))
		lines.append_array(RunText.exchange_effects(result, battle))
		if result.seal_broken:
			lines.append(Localization.text("journal.priest_transition"))
		if result.block_breach:
			lines.append(Localization.text("journal.breach", {"block": result.hero_block_broken}))
		if result.corruption_gained > 0:
			lines.append(Localization.text("hud.blight_gain", {"count": result.corruption_gained}))
		lines.append("")
	if battle.round_number > battle.turn_history.size():
		lines.append_array(RunText.turn_start_effects(battle.turn_start, battle.round_number, battle.modifier_sources))
	if lines.is_empty():
		lines.append(Localization.text("journal.empty"))
	if not last_outcome.is_empty():
		if last_outcome.phase == "won" and is_boss:
			lines.append(Localization.text("hud.won"))
		lines.append(Localization.quantity("journal.outcome", last_outcome.count, {
			"outcome": Localization.text("phase." + str(last_outcome.phase)),
			"hp": last_outcome.hp,
		}))
	history.text = "\n".join(lines)
	history.scroll_to_line(history.get_line_count() - 1)
