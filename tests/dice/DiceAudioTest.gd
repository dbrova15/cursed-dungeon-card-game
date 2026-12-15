extends Node

const Rig := preload("res://tests/dice/DiceAudioRig.gd")
const BoardView := preload("res://game/board/Board.gd")
const Profile := preload("res://game/board/dice/DiceImpactProfile.gd")
const CATEGORY_NAMES := ["слабкий", "середній", "сильний"]
const REPEAT_COUNT := 10

@onready var board: BoardView = $Board
@onready var rig := Rig.new(board)
@onready var scenario: OptionButton = %Scenario
@onready var samples: OptionButton = %Samples
@onready var level: HSlider = %Volume
@onready var run_button: Button = %Roll
@onready var source_info: Label = %SourceInfo
@onready var stats: Label = %Stats
@onready var latest: Label = %Latest

var _streams: Array[AudioStream] = []
var _candidates := 0
var _accepted := 0
var _duplicate := 0
var _token := 0

func _ready() -> void:
	board.die.collect_metrics = true
	board.dice_audio.collect_metrics = true
	board.die.contact_evaluated.connect(on_contact)
	board.dice_audio.playback_checked.connect(on_playback)
	for option: String in ["Низьке падіння", "Високе падіння", "Удар кутом", "Перекочування", "Нерухомий контакт", "10 кидків"]:
		scenario.add_item(option)
	for category in Profile.Category.values():
		for sample: AudioStream in board.dice_audio.profile.samples(category):
			if sample != null:
				_streams.append(sample)
				samples.add_item("%s · %s" % [CATEGORY_NAMES[category], sample.resource_path.get_file()])
	var backend: String = ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT")
	if backend == "DEFAULT":
		backend = "GodotPhysics3D"
	source_info.text = "%s · %d Гц\n%s · тимчасові семпли" % [
		backend, Engine.physics_ticks_per_second, board.dice_audio.profile.material_pair]
	update_stats()

func run_scenario() -> void:
	run_button.disabled = true
	_candidates = 0
	_accepted = 0
	_duplicate = 0
	latest.text = "Очікування контакту"
	update_stats()
	if scenario.selected == 5:
		rig.configure(Rig.Scenario.NORMAL)
		for index in REPEAT_COUNT:
			_token += 1
			board.roll(index % 6 + 1, _token)
			await board.landed
	else:
		var selection := [Rig.Scenario.LOW, Rig.Scenario.HIGH, Rig.Scenario.CORNER,
			Rig.Scenario.ROLLING, Rig.Scenario.STILL]
		rig.configure(selection[scenario.selected])
		_token += 1
		board.roll(1, _token)
		if selection[scenario.selected] == Rig.Scenario.STILL:
			board.set_physics_process(false)
			await get_tree().create_timer(5.0).timeout
			board.cancel_roll()
		else:
			await board.landed
	run_button.disabled = false

func on_contact(_roll_id: int, _tick: int, _points: int, _collider: int,
		strength: float, reason: StringName, _elapsed_usec: int) -> void:
	_candidates += 1
	if strength >= 0.0:
		_accepted += 1
	elif reason in [&"cooldown", &"support"]:
		_duplicate += 1
	update_stats()

func on_playback(roll_id: int, tick: int, contact_usec: int, playback_usec: int,
		strength: float, category: int, sample_path: String, gain: float, voices: int, reason: StringName) -> void:
	latest.text = "Кидок %d · такт %d · %s\nСила %.2f · %.1f dB · голосів %d\n%s · %.2f мс · %s" % [
		roll_id, tick, CATEGORY_NAMES[category], strength, gain, voices, sample_path.get_file(),
		(playback_usec - contact_usec) / 1000.0, reason]

func update_stats() -> void:
	stats.text = "Кандидати %d · удари %d\nВідсіяні дублікати й опора %d" % [_candidates, _accepted, _duplicate]

func preview_sample() -> void:
	if samples.selected >= 0:
		board.dice_audio.audition(_streams[samples.selected], level.value - 9.0)

func change_volume(value: float) -> void:
	board.dice_audio.trim_db = value

func change_mute(value: bool) -> void:
	board.dice_audio.set_sound_muted(value)

func change_variation(value: bool) -> void:
	board.dice_audio.variation = value
