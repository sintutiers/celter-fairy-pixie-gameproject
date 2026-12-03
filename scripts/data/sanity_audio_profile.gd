# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityAudio]. Base game default = base:sanity_audio.
class_name SanityAudioProfile
extends Profile

## Low pass cutoff in Hz /[member SanityComponent.zone], 0 = lowest. 20500 = open.
@export var cutoff_per_zone: PackedFloat32Array = PackedFloat32Array([500.0, 1200.0, 4000.0, 20500.0])
## Music pitch /zone. < 1 = lower + slower sounding.
@export var pitch_per_zone: PackedFloat32Array = PackedFloat32Array([0.9, 0.95, 0.98, 1.0])
## Seconds to fade between zones.
@export var fade_time: float = 1.5
## Wrong sounds, played at random spots near player.
@export var whispers: Array[AudioStream]
## Highest zone whispers play in.
@export var whisper_zone: int = 1
## Seconds between whispers.
@export var whisper_interval: float = 5.0
## Whisper distance from player in metres.
@export var whisper_distance: float = 4.0
## Seconds caption stays.
@export var subtitle_time: float = 2.5
