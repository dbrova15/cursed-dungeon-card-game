extends Node

const Profile := preload("res://game/board/dice/DiceImpactProfile.gd")

signal playback_checked(token: int, tick: int, contact_usec: int, playback_usec: int,
	strength: float, category: int, sample_path: String, gain_db: float, voices: int, reason: StringName)

@export var profile: Profile
@export var bus: StringName = &"SFX"
@export_range(4, 16, 1) var voice_capacity := 8
@export_range(-36.0, 0.0, 0.1, "suffix:dB") var trim_db := 0.0
@export var muted := false
@export var variation := true

var collect_metrics := false
var _voices: Array[AudioStreamPlayer] = []
var _levels := PackedFloat32Array()
var _random := RandomNumberGenerator.new()
var _last_sample: AudioStream
var _missing_reported := false
var _sfx_bus := -1

func _ready() -> void:
	_sfx_bus = AudioServer.get_bus_index(bus)
	_random.randomize()
	for index in voice_capacity:
		var voice := AudioStreamPlayer.new()
		voice.name = "DiceVoice%d" % (index + 1)
		voice.bus = bus
		add_child(voice)
		_voices.append(voice)
		_levels.append(0.0)

func stop_voices() -> void:
	for voice in _voices:
		voice.stop()

func voice_count() -> int:
	var playing := 0
	for voice in _voices:
		playing += int(voice.playing)
	return playing

func set_sound_muted(value: bool) -> void:
	muted = value
	if muted:
		stop_voices()

func play_impact(token: int, tick: int, contact_usec: int, _position: Vector3, strength: float) -> void:
	var category := profile.category(strength) if profile != null else Profile.Category.WEAK
	if muted or (_sfx_bus >= 0 and (AudioServer.is_bus_mute(_sfx_bus)
			or AudioServer.get_bus_volume_db(_sfx_bus) <= -79.0)):
		report(token, tick, contact_usec, strength, category, null, 0.0, &"muted")
		return
	var sample := choose_sample(category)
	if sample == null:
		report(token, tick, contact_usec, strength, category, null, 0.0, &"missing")
		return
	var slot := select_voice(strength)
	if slot < 0:
		report(token, tick, contact_usec, strength, category, sample, 0.0, &"pool_full")
		return
	# За більшого пулу зберігаємо запас сумарного рівня восьми голосів.
	var pool_trim := linear_to_db(8.0 / maxf(8.0, voice_capacity))
	var gain := lerpf(profile.quiet_db, profile.loud_db, strength) + trim_db + pool_trim
	var pitch := 1.0
	if variation:
		pitch += _random.randf_range(-profile.pitch_variation, profile.pitch_variation)
		gain += _random.randf_range(-profile.gain_variation_db, profile.gain_variation_db)
	play_voice(slot, sample, strength, gain, pitch)
	_last_sample = sample
	report(token, tick, contact_usec, strength, category, sample, gain, &"played")

func audition(sample: AudioStream, gain_db: float) -> void:
	if sample == null or muted:
		return
	var slot := select_voice(1.0)
	if slot >= 0:
		play_voice(slot, sample, 1.0, gain_db, 1.0)

func select_voice(strength: float) -> int:
	var weakest := -1
	for index in _voices.size():
		if not _voices[index].playing:
			return index
		if _levels[index] < strength and (weakest < 0 or _levels[index] < _levels[weakest]):
			weakest = index
	return weakest

func play_voice(slot: int, sample: AudioStream, strength: float, gain: float, pitch: float) -> void:
	var voice := _voices[slot]
	voice.stop()
	voice.stream = sample
	voice.volume_db = gain
	voice.pitch_scale = pitch
	_levels[slot] = strength
	voice.play()

func choose_sample(category: Profile.Category) -> AudioStream:
	if profile != null:
		var sample := valid_sample(profile.samples(category))
		if sample != null:
			return sample
		for alternate in Profile.Category.values():
			if alternate != category:
				sample = valid_sample(profile.samples(alternate))
				if sample != null:
					warn_missing()
					return sample
	warn_missing()
	return null

func valid_sample(samples: Array[AudioStream]) -> AudioStream:
	if samples.is_empty():
		return null
	var offset := _random.randi_range(0, samples.size() - 1) if variation else 0
	var previous: AudioStream
	for index in samples.size():
		var sample := samples[(index + offset) % samples.size()]
		if sample == null or sample.get_length() <= 0.0:
			continue
		if sample != _last_sample:
			return sample
		previous = sample
	return previous

func warn_missing() -> void:
	if not _missing_reported:
		_missing_reported = true
		push_warning("Профіль кубика не має придатного семпла в одній або кількох категоріях.")

func report(token: int, tick: int, contact_usec: int, strength: float, category: int,
		sample: AudioStream, gain: float, reason: StringName) -> void:
	if collect_metrics:
		var path := sample.resource_path if sample != null else ""
		playback_checked.emit(token, tick, contact_usec, Time.get_ticks_usec(),
			strength, category, path, gain, voice_count(), reason)
