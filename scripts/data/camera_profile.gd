# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for player camera of level rig, see [PlayerCameraTuning].
class_name CameraProfile
extends Profile

## Metres behind follow point, pulls closer when wall is in between.
@export var spring_length: float = 4.5
## Point camera orbits, from player origin.
@export var follow_offset: Vector3 = Vector3.ZERO
## Lag /axis, 0 on every axis = damping off.
@export var follow_damping_value: Vector3 = Vector3(0.05, 0.05, 0.05)
## Vertical, in degrees.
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
