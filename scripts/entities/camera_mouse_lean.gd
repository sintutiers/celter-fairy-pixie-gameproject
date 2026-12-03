# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Leans third person camera slightly toward mouse cursor. Camera keeps facing forward,
## cursor at screen edge turns it by <= max_degrees.
## Must be child of [PhantomCamera3D] in third person follow mode. Turns it through
## [method PhantomCamera3D.set_third_person_rotation_degrees], same as addon docs do for mouse look.
## While [member DebugCommands.is_free_looking] mouse turns it all the way around instead.
class_name CameraMouseLean
extends Node

const DEFAULT_PROFILE_ID: String = "base:camera_lean"
## Numbers, shared by everything w/ same profile. ∅ = DEFAULT_PROFILE_ID.
@export var profile: CameraLeanProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile

var _lean: Vector2 = Vector2.ZERO

@onready var _camera: PhantomCamera3D = get_parent() as PhantomCamera3D
# forward direction lean is added to: camera rotation in level scene
# read here ∵ addon reparents camera under its spring arm after ready
@onready var _base_degrees: Vector3 = _camera.global_rotation_degrees if _camera else Vector3.ZERO


func _ready() -> void:
	if not _camera or _camera.get_follow_mode() != PhantomCamera3D.FollowMode.THIRD_PERSON:
		Log.error("%s: parent must be PhantomCamera3D in third person follow mode" % name)
		set_process(false)
		set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if not motion or not DebugCommands.is_free_looking:
		return
	var degrees: Vector3 = _camera.get_third_person_rotation_degrees()
	degrees.x = clampf(
		degrees.x - motion.relative.y * profile.free_look_sensitivity,
		profile.free_look_pitch_range.x,
		profile.free_look_pitch_range.y,
	)
	degrees.y = wrapf(degrees.y - motion.relative.x * profile.free_look_sensitivity, 0.0, 360.0)
	_camera.set_third_person_rotation_degrees(degrees)


func _process(delta: float) -> void:
	# free look owns rotation, lean snaps back to forward once it is off
	if DebugCommands.is_free_looking:
		return
	var viewport: Viewport = get_viewport()
	var half_size: Vector2 = viewport.get_visible_rect().size / 2.0
	var offset: Vector2 = ((viewport.get_mouse_position() - half_size) / half_size).clampf(-1.0, 1.0)
	var target: Vector2 = Vector2(-offset.y * profile.max_degrees.x, -offset.x * profile.max_degrees.y)
	_lean = _lean.lerp(target, 1.0 - exp(-profile.smoothing * delta))
	_camera.set_third_person_rotation_degrees(_base_degrees + Vector3(_lean.x, _lean.y, 0.0))
