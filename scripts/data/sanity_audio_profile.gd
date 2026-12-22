# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityAudio]. Zone = [member SanityComponent.zone], 0 = lowest.
class_name SanityAudioProfile
extends Profile

## Low pass in Hz, 20500 = open.
@export var cutoff_per_zone: PackedFloat32Array = PackedFloat32Array([500.0, 1200.0, 4000.0, 20500.0])
## Of music, < 1 = lower + slower.
@export var pitch_per_zone: PackedFloat32Array = PackedFloat32Array([0.9, 0.95, 0.98, 1.0])
## Seconds.
@export var fade_time: float = 1.5
## Played at random spots near player.
@export var whispers: Array[AudioStream]
## Highest zone whispers play in.
@export var whisper_zone: int = 1
## Seconds.
@export var whisper_interval: float = 5.0
## Metres from player.
@export var whisper_distance: float = 4.0
## Seconds.
@export var subtitle_time: float = 2.5
