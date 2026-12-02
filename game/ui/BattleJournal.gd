extends Control

@export var info_label: Label
@export_range(0.3, 3.0) var float_seconds := 1.0

@onready var button: Button = $Toggle
@onready var panel: PanelContainer = $HistoryPanel
@onready var heading: Label = $HistoryPanel/Column/Header/Heading
@onready var history: RichTextLabel = $HistoryPanel/Column/History
@onready var summary: Label = $Summary
@onready var summary_timer: Timer = $SummaryTimer
@onready var floats: Control = $Floats

var battle: DungeonBattle
var outcome_line := ""
var float_animation: Tween

func sync_battle(current: DungeonBattle, show_summary: bool) -> void:
	if current != battle:
		battle = current
		outcome_line = ""
		panel.hide()
		clear_summary()
		clear_floats()
	elif not show_summary:
		clear_summary()
	button.visible = battle != null

func announce(current: DungeonBattle, outcome: String, hero_hp: int) -> void:
	sync_battle(current, true)
	var result := current.turn_history.back() as DungeonBattle.TurnResult
	if not outcome.is_empty():
		outcome_line = "%s · Ходів %d · HP героя %d" % [outcome, current.turn_history.size(), hero_hp]
	if panel.visible:
		update_history()
	summary.text = turn_line(result)
	info_label.hide()
	summary.show()
	summary_timer.start()
	show_floats(result)

func turn_line(result: DungeonBattle.TurnResult) -> String:
	var line := "Хід %d · Ворог %s HP · Герой %s HP" % [
		result.number, hp_change(result.enemy_hp_lost), hp_change(result.hero_hp_lost)]
	if result.hero_block_used > 0:
		line += " · Герой заблокував %d" % result.hero_block_used
	if result.enemy_block_used > 0:
		line += " · Ворог заблокував %d" % result.enemy_block_used
	return line

func hp_change(lost: int) -> String:
	return "−%d" % lost if lost > 0 else "0"

func clear_summary() -> void:
	summary_timer.stop()
	summary.hide()
	info_label.show()

func clear_floats() -> void:
	if float_animation:
		float_animation.kill()
	floats.hide()

func show_floats(result: DungeonBattle.TurnResult) -> void:
	clear_floats()
	$Floats/Enemy.text = "−%d HP" % result.enemy_hp_lost if result.enemy_hp_lost > 0 else ""
	$Floats/EnemyBlock.text = block_text(result.enemy_block_used)
	$Floats/Hero.text = "−%d HP" % result.hero_hp_lost if result.hero_hp_lost > 0 else ""
	$Floats/HeroBlock.text = block_text(result.hero_block_used)
	floats.position.y = 0
	floats.modulate.a = 1.0
	floats.show()
	float_animation = create_tween().set_parallel()
	float_animation.tween_property(floats, "position:y", -44.0, float_seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	float_animation.tween_property(floats, "modulate:a", 0.0, float_seconds * 0.65).set_delay(float_seconds * 0.35)
	float_animation.finished.connect(floats.hide)

func block_text(absorbed: int) -> String:
	return "%d заблоковано" % absorbed if absorbed > 0 else ""

func toggle_history() -> void:
	if panel.visible:
		panel.hide()
	elif battle != null:
		panel.show()
		update_history()

func update_history() -> void:
	heading.text = battle.enemy.name
	var lines: PackedStringArray = []
	for result in battle.turn_history:
		lines.append(turn_line(result))
		if result.seal_broken:
			lines.append("Печать зруйновано")
		if result.block_breach:
			lines.append("Пролом захисту · втрачено %d блоку між ударами" % result.hero_block_broken)
		if result.corruption_gained > 0:
			lines.append("Скверна +%d" % result.corruption_gained)
		lines.append("")
	if lines.is_empty():
		lines.append("Розіграні ходи з’являться тут.")
	if not outcome_line.is_empty():
		lines.append(outcome_line)
	history.text = "\n".join(lines)
	history.scroll_to_line(history.get_line_count() - 1)
