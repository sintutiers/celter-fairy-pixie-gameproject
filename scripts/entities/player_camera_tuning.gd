# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Puts [CameraProfile] on parent [PhantomCamera3D], again on every profile change ∴ mod patches + console show live.
## Must be child ∴ runs before cameras own _ready + spring arm is made w/ profile length.
class_name PlayerCameraTuning
extends Node

const DEFAULT_PROFILE_ID: String = "base:camera"
## ∅ = DEFAULT_PROFILE_ID.
@export var profile: CameraProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile

@onready var _camera: PhantomCamera3D = get_parent() as PhantomCamera3D


func _ready() -> void:
	if not _camera or not profile:
		Log.error("%s: needs PhantomCamera3D parent + profile" % name)
		return
	profile.changed.connect(_apply_profile)
	_apply_profile()


func _apply_profile() -> void:
	_camera.set_spring_length(profile.spring_length)
	_camera.set_follow_offset(profile.follow_offset)
	_camera.set_follow_damping(profile.follow_damping_value != Vector3.ZERO)
	_camera.set_follow_damping_value(profile.follow_damping_value)
	_camera.set_fov(profile.fov)
