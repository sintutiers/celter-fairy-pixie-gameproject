# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [Wisp]. Default one = core_wisp:wisp, variants use based_on.
class_name WispProfile
extends Profile

## Swings until it dies.
@export var hits: int = 3
## Sanity lost per touch.
@export var touch_sanity: float = 8.0
## Metres /second it floats at player.
@export var speed: float = 2.0
## Starts chasing when player is this close, in metres.
@export var chase_range: float = 9.0
## How far a swing/touch throws it back, in metres.
@export var knockback: float = 2.5
## chase_range while player carries reveal_item, in metres.
@export var reveal_chase_range: float = 16.0
## Highest sanity zone it gets faster in (FDD: sanity affects combat?).
@export var low_sanity_zone: int = 1
## speed multiplier at/below low_sanity_zone.
@export var low_sanity_speed_scale: float = 1.5


func check_values() -> bool:
	if hits < 1 or speed < 0.0 or chase_range < 0.0:
		Log.error("%s: hits must be >= 1, speed + chase_range >= 0" % resource_path)
		return false
	return true
