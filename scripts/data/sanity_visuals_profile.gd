# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityVisualsComponent]. Base game default = base:sanity_visuals.
class_name SanityVisualsProfile
extends Profile

## Effect strength (0 to 1) /zone, index = [member SanityComponent.zone].
## Needs [member SanityComponent.thresholds] size + 1 entries.
@export var strength_per_zone: PackedFloat32Array = PackedFloat32Array([1.0, 0.6, 0.3, 0.0])
## Seconds to fade from one zone strength to next.
@export var fade_time: float = 1.5
## How far camera sways at full strength, in metres. 0 = no shake.
@export var shake_distance: float = 0.04
## Higher = faster sway.
@export var shake_speed: float = 5.0
