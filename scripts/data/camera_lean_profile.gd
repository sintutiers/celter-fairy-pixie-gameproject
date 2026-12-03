# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [CameraMouseLean]. Base game default = base:camera_lean.
class_name CameraLeanProfile
extends Profile

## Turn at screen edge: x = up + down, y = left + right.
@export var max_degrees: Vector2 = Vector2(2.0, 4.0)
## Higher = catches up w/ cursor faster.
@export var smoothing: float = 4.0
## Free look turn in degrees per mouse pixel.
@export var free_look_sensitivity: float = 0.15
## Free look pitch in degrees, x = lowest (looking down), y = highest.
@export var free_look_pitch_range: Vector2 = Vector2(-80.0, 60.0)
