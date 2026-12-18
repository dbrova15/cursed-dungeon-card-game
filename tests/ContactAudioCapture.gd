extends RefCounted

const ONSET_AMPLITUDE := 0.002
const CAPTURE_BUS := &"ContactCapture"
const SHIELD_BUS := &"ContactCaptureShield"
const SWORD_BUS := &"ContactCaptureSword"

var capture := AudioEffectCapture.new()
var shield: AudioStreamPlayer
var sword: AudioStreamPlayer
var shield_original_bus: StringName
var sword_original_bus: StringName
var shield_onset := -1
var sword_onset := -1
var frames_read := 0

func _init(shield_player: AudioStreamPlayer, sword_player: AudioStreamPlayer) -> void:
	shield = shield_player
	sword = sword_player
	shield_original_bus = shield.bus
	sword_original_bus = sword.bus
	capture.buffer_length = 1.5
	add_bus(CAPTURE_BUS, shield_original_bus, capture)
	# Обидва сигнали потрапляють у той самий буфер і мають спільний відлік семплів.
	add_channel(SHIELD_BUS, -1.0)
	add_channel(SWORD_BUS, 1.0)
	shield.bus = SHIELD_BUS
	sword.bus = SWORD_BUS

func add_channel(bus_name: StringName, pan: float) -> void:
	var panner := AudioEffectPanner.new()
	panner.pan = pan
	add_bus(bus_name, CAPTURE_BUS, panner)

func add_bus(bus_name: StringName, output: StringName, effect: AudioEffect) -> void:
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, output)
	AudioServer.add_bus_effect(index, effect)

func read_onsets() -> bool:
	var frames := capture.get_buffer(capture.get_frames_available())
	for i in frames.size():
		if shield_onset < 0 and absf(frames[i].x) >= ONSET_AMPLITUDE:
			shield_onset = frames_read + i
		if sword_onset < 0 and absf(frames[i].y) >= ONSET_AMPLITUDE:
			sword_onset = frames_read + i
	frames_read += frames.size()
	return shield_onset >= 0 and sword_onset >= 0

func onset_gap() -> float:
	return float(sword_onset - shield_onset) / AudioServer.get_mix_rate()

func close() -> void:
	shield.stop()
	sword.stop()
	shield.bus = shield_original_bus
	sword.bus = sword_original_bus
	for bus in [SWORD_BUS, SHIELD_BUS, CAPTURE_BUS]:
		AudioServer.remove_bus(AudioServer.get_bus_index(bus))
