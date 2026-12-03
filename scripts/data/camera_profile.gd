# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for player camera of level rig, put on its [PhantomCamera3D] by [PlayerCameraTuning].
## Base game default = base:camera. Level w/ level_rig.tscn picks variant on its CameraTuning (Editable Children).
class_name CameraProfile
extends Profile

## Distance behind follow point, [member PhantomCamera3D.spring_length]. Spring arm pulls closer when wall is in between.
@export var spring_length: float = 4.5
## Point camera orbits, from player origin, [member PhantomCamera3D.follow_offset].
@export var follow_offset: Vector3 = Vector3.ZERO
## Lag /axis, [member PhantomCamera3D.follow_damping_value]. 0 on every axis = damping off.
@export var follow_damping_value: Vector3 = Vector3(0.05, 0.05, 0.05)
## Vertical fov in degrees, goes through cameras [Camera3DResource].
@export var fov: float = 75.0


func check_values() -> bool:
	var is_valid: bool = true
	if spring_length <= 0.0:
		Log.error("%s: spring_length must be above 0" % resource_path)
		is_valid = false
	if fov <= 0.0 or fov >= 180.0:
		Log.error("%s: fov must be between 0 + 180" % resource_path)
		is_valid = false
	return is_valid
