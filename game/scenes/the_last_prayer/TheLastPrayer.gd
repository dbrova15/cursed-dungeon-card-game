extends Control

const Stage := preload("res://game/scenes/the_last_prayer/TheLastPrayerStage.gd")
const MotionProfile := preload("res://game/scenes/the_last_prayer/PrayerMotionProfile.gd")

@export_enum("full", "reduced", "static") var initial_quality: String = "full"
@export var full_profile: MotionProfile = preload("res://game/scenes/the_last_prayer/resources/full.tres")
@export var reduced_profile: MotionProfile = preload("res://game/scenes/the_last_prayer/resources/reduced.tres")
@export var static_profile: MotionProfile = preload("res://game/scenes/the_last_prayer/resources/static.tres")
@export var initially_active: bool = true
@export var initial_motion_enabled: bool = true

var _quality: StringName
var _active_override: Variant = null
var _motion_override: Variant = null

@onready var _viewport: SubViewport = $RenderViewport
@onready var _stage: Stage = $RenderViewport/Stage

func _ready() -> void:
	if _quality == &"":
		_quality = StringName(initial_quality)
	visibility_changed.connect(_refresh)
	_refresh()

func set_active(value: bool) -> void:
	_active_override = value
	if is_node_ready():
		_refresh()

func set_motion_enabled(value: bool) -> void:
	_motion_override = value
	if is_node_ready():
		_refresh()

func set_quality_preset(preset: StringName) -> void:
	if preset not in [&"full", &"reduced", &"static"] or preset == _quality:
		return
	_quality = preset
	if is_node_ready():
		_refresh()

func get_quality_preset() -> StringName:
	return _quality if _quality != &"" else StringName(initial_quality)

func set_effect_enabled(effect: StringName, enabled: bool) -> void:
	if is_node_ready() and _stage.set_effect_enabled(effect, enabled):
		_refresh()

func _refresh() -> void:
	var profile := _get_profile()
	var active := initially_active if _active_override == null else bool(_active_override)
	var motion := initial_motion_enabled if _motion_override == null else bool(_motion_override)
	var presented := active and is_visible_in_tree()
	var advancing := presented and motion and profile.advances_time
	_stage.configure(profile, presented, advancing)
	if not presented:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif advancing:
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	else:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _get_profile() -> MotionProfile:
	match _quality:
		&"reduced":
			return reduced_profile if reduced_profile != null else preload("res://game/scenes/the_last_prayer/resources/reduced.tres")
		&"static":
			return static_profile if static_profile != null else preload("res://game/scenes/the_last_prayer/resources/static.tres")
	return full_profile if full_profile != null else preload("res://game/scenes/the_last_prayer/resources/full.tres")
