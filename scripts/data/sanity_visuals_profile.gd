# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityVisualsComponent].
class_name SanityVisualsProfile
extends Profile

## 0 to 1, index = [member SanityComponent.zone].
## Needs [member SanityComponent.thresholds] size + 1 entries.
@export var strength_per_zone: PackedFloat32Array = PackedFloat32Array([1.0, 0.6, 0.3, 0.0])
## Seconds between zone strengths.
@export var fade_time: float = 1.5
## Camera sway at full strength, in metres.
@export var shake_distance: float = 0.04
@export var shake_speed: float = 5.0
