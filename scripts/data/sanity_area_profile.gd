# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityArea].
class_name SanityAreaProfile
extends Profile

@export var pauses_drain: bool = true
## Added to normal drain while inside, pauses w/ it.
@export var extra_drain_per_second: float = 0.0
@export var first_entry_sanity: float = 10.0
@export_group("Sound")
## Must loop, plays while player is inside. ∅ = silent.
@export var sound: AudioStream
@export var sound_bus: StringName = &"SFX"
## dB, on walk in to after sound_rise_time ∴ staying gets worse.
@export var sound_volume_db: Vector2 = Vector2(-26.0, -9.0)
## Seconds.
@export var sound_rise_time: float = 2.5
@export var sound_fade_time: float = 0.4
