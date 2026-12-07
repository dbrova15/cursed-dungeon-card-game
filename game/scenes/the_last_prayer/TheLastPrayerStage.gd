extends Node2D

const MotionProfile := preload("res://game/scenes/the_last_prayer/PrayerMotionProfile.gd")
const Candle := preload("res://game/scenes/the_last_prayer/AnimatedCandle.gd")
const BatFlight := preload("res://game/scenes/the_last_prayer/GateBats.gd")

@export_range(0.0, 0.6, 0.01) var base_fire_energy: float = 0.28
@export_range(0.1, 3.0, 0.05) var fire_animation_speed: float = 1.0
@export_range(0.1, 3.0, 0.05) var cape_animation_speed: float = 1.0

var animation_time: float = 0.0
var _profile: MotionProfile
var _advancing := false
var _presented := false
var _light_enabled := true
var _effects: Dictionary[StringName, CanvasItem]
var _animated_materials: Array[ShaderMaterial] = []
var _candles: Array[Candle] = []

@onready var _environment: ShaderMaterial = $Background.material as ShaderMaterial
@onready var _fire: ShaderMaterial = $Brazier/Fire.material as ShaderMaterial
@onready var _coals: ShaderMaterial = $Brazier/Coals.material as ShaderMaterial
@onready var _glow: ShaderMaterial = $Brazier/LocalGlow.material as ShaderMaterial
@onready var _brazier: ShaderMaterial = $Brazier/Body.material as ShaderMaterial
@onready var _armor: ShaderMaterial = $Knight/Body.material as ShaderMaterial
@onready var _cape: ShaderMaterial = $Knight/Cape.material as ShaderMaterial
@onready var _banner_left: ShaderMaterial = $Banners/BannerLeft.material as ShaderMaterial
@onready var _banner_right: ShaderMaterial = $Banners/BannerRight.material as ShaderMaterial
@onready var _fog_behind: ShaderMaterial = $FogBehindGate.material as ShaderMaterial
@onready var _fog_threshold: ShaderMaterial = $FogAtGate.material as ShaderMaterial
@onready var _fog_floor: ShaderMaterial = $FogAlongFloor.material as ShaderMaterial
@onready var _bats: BatFlight = $GateBats
@onready var _particles: Node2D = $Brazier/Particles
@onready var _smoke: GPUParticles2D = $Brazier/Particles/Smoke
@onready var _embers: GPUParticles2D = $Brazier/Particles/Embers

func _ready() -> void:
	_effects = {
		&"cape": $Knight/Cape, &"fire": $Brazier/Fire, &"smoke": _smoke, &"embers": _embers,
		&"fog_behind": $FogBehindGate, &"fog_threshold": $FogAtGate, &"fog_floor": $FogAlongFloor,
		&"banners": $Banners, &"bats": _bats, &"candles": $Candles, &"coals": $Brazier/Coals, &"gate_probe": $GateProbe,
	}
	_animated_materials = [_banner_left, _banner_right, _fog_behind, _fog_threshold, _fog_floor]
	for node in $Candles.get_children():
		var candle := node as Candle
		if candle != null:
			_candles.append(candle)
	set_process(false)

func configure(profile: MotionProfile, presented: bool, advancing: bool) -> void:
	_profile = profile
	_presented = presented
	_advancing = advancing
	_cape.set_shader_parameter(&"motion", profile.cloth_motion)
	_banner_left.set_shader_parameter(&"motion", profile.cloth_motion)
	_banner_right.set_shader_parameter(&"motion", profile.cloth_motion)
	_fire.set_shader_parameter(&"motion", profile.fire_motion)
	for material in [_fog_behind, _fog_threshold, _fog_floor]:
		material.set_shader_parameter(&"motion", profile.fog_motion)
	# Емітер із нульовою швидкістю може зберігати частинки попереднього кадру.
	_particles.visible = profile.particle_ratio > 0.0
	_configure_particles(_smoke)
	_configure_particles(_embers)
	_paint_frame()
	set_process(advancing)

func set_effect_enabled(effect: StringName, enabled: bool) -> bool:
	if effect == &"light":
		_light_enabled = enabled
		_paint_frame()
		return true
	var target := _effects.get(effect) as CanvasItem
	if target == null:
		return false
	target.visible = enabled
	var particles := target as GPUParticles2D
	if particles != null:
		_configure_particles(particles)
	return true

func _process(delta: float) -> void:
	animation_time += delta
	_paint_frame()

func _configure_particles(emitter: GPUParticles2D) -> void:
	var allowed := _profile.particle_ratio > 0.0 and emitter.visible
	emitter.amount_ratio = _profile.particle_ratio if allowed else 0.0
	emitter.speed_scale = 1.0 if _advancing and allowed else 0.0
	# Поза активним viewport залишаємо стан частинок для безперервного відновлення.
	if not allowed:
		emitter.emitting = false
	elif _presented and _advancing and not emitter.emitting:
		emitter.emitting = true

func _paint_frame() -> void:
	var t := animation_time
	var fire_time := t * fire_animation_speed
	var flutter := sin(fire_time * 1.71 + 0.28) * 0.49 + sin(fire_time * 4.37 + 1.2) * 0.30 + sin(fire_time * 8.71) * 0.21
	var energy := base_fire_energy * (1.0 + 0.18 * flutter * _profile.flicker)
	if not _light_enabled:
		energy = 0.0
	for material in _animated_materials:
		material.set_shader_parameter(&"animation_time", t)
	_cape.set_shader_parameter(&"animation_time", t * cape_animation_speed)
	_fire.set_shader_parameter(&"animation_time", fire_time)
	for material in [_environment, _armor, _cape, _brazier]:
		material.set_shader_parameter(&"fire_energy", energy)
	_fire.set_shader_parameter(&"flicker", 1.0 + flutter * 0.16 * _profile.flicker)
	_coals.set_shader_parameter(&"heat_gain", 1.0 + _profile.flicker * (flutter * 0.11 + sin(t * 1.11) * 0.10))
	_glow.set_shader_parameter(&"strength", energy * 0.24)
	_bats.sample(t, _profile.advances_time and _bats.visible)
	for candle in _candles:
		candle.sample(t, _profile.candle_motion, _profile.flicker)
