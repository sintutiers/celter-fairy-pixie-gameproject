# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [ThreatFeedbackComponent]: what plays while enemies are near + when sanity
## takes a hit ([signal SanityComponent.damaged]). Swap /level like [MovementProfile].
## Screen effects are scaled by Sanity Effects option, camera by Camera Shake option, see [GameSettings].
## Each effect has own enabled toggle ∴ look can be tried w/o losing its numbers.
class_name ThreatFeedbackProfile
extends Resource

@export_group("Nearness")
## Nodes in this group count as enemies, they join it themselves (e.g. [Wisp]).
@export var enemy_group: StringName = ThreatFeedbackComponent.ENEMY_GROUP_DEFAULT
## Effects start when nearest enemy is this close, in metres.
@export var near_distance: float = 10.0
## Effects are full at this distance + closer, in metres.
@export var full_distance: float = 2.0
## Seconds effects take to follow new nearness ∴ they dont jump when enemy dies.
@export var nearness_smoothing: float = 0.4

@export_group("Nearness Vignette")
## Screen edges darken w/ nearness + pulse on heartbeat.
@export var vignette_enabled: bool = true
## Edge darkness at full nearness, 0 to 1.
@export_range(0.0, 1.0, 0.01) var vignette_strength: float = 0.6
## Vignette color, alpha = how opaque edges get.
@export var vignette_color: Color = Color(0.35, 0.0, 0.04, 1.0)
## Part of vignette that pulses on heartbeat, 0 = steady.
@export_range(0.0, 1.0, 0.01) var vignette_pulse: float = 0.4

@export_group("Nearness Heartbeat")
## Heartbeat gets louder + faster w/ nearness.
@export var heartbeat_enabled: bool = true
## One beat. Needed while [member heartbeat_enabled] is on.
@export var heartbeat_sound: AudioStream
## Beats /minute at near distance (x) + full distance (y).
@export var heartbeat_bpm: Vector2 = Vector2(60.0, 140.0)
## Volume at near distance (x) + full distance (y), in dB.
@export var heartbeat_volume_db: Vector2 = Vector2(-24.0, -4.0)
## Audio bus heartbeat plays on.
@export var heartbeat_bus: StringName = &"SFX"

@export_group("Nearness Camera")
## Camera sways + view narrows w/ nearness, on top of sanity zone sway.
@export var camera_unease_enabled: bool = false
## Extra camera sway at full nearness, in metres.
@export var camera_unease_shake: float = 0.03
## FOV multiplier at full nearness, < 1 = view closes in.
@export_range(0.5, 1.0, 0.01) var camera_unease_fov_scale: float = 0.92

@export_group("Nearness Rumble")
## Gamepad pulses on each heartbeat w/ nearness.
@export var rumble_enabled: bool = false
## Weak (x) + strong (y) motor at full nearness, 0 to 1.
@export var rumble_strength: Vector2 = Vector2(0.15, 0.0)
## Seconds /pulse.
@export var rumble_time: float = 0.12

@export_group("Damage")
## Sanity lost in one hit that plays damage effects at full strength, smaller hits less.
@export var full_damage: float = 10.0

@export_group("Damage Meter Jolt")
## Sanity meter shakes sideways + flashes, drawn by [SanityMeter].
@export var meter_jolt_enabled: bool = true
## Sideways shake at full damage, in pixels.
@export var meter_jolt_distance: float = 14.0
## Seconds jolt lasts.
@export var meter_jolt_time: float = 0.35
## Bar tint at start of jolt, fades back to white.
@export var meter_jolt_color: Color = Color(1.0, 0.4, 0.4, 1.0)

@export_group("Damage Flash")
## Screen flashes in [member flash_color].
@export var flash_enabled: bool = false
## Flash color, alpha = how opaque.
@export var flash_color: Color = Color(0.8, 0.05, 0.05, 1.0)
## Flash cover at full damage, 0 to 1.
@export_range(0.0, 1.0, 0.01) var flash_strength: float = 0.35
## Seconds flash takes to fade.
@export var flash_time: float = 0.4

@export_group("Damage Camera Shake")
## Camera kicks + settles.
@export var damage_shake_enabled: bool = false
## Sway at full damage, in metres.
@export var damage_shake_distance: float = 0.12
## Seconds shake takes to settle.
@export var damage_shake_time: float = 0.3

@export_group("Damage Sound")
## Plays [member hit_sound] on hit.
@export var hit_sound_enabled: bool = true
## Needed while [member hit_sound_enabled] is on.
@export var hit_sound: AudioStream
## Audio bus hit sound plays on.
@export var hit_sound_bus: StringName = &"SFX"


## Nearness 0 to 1 for enemy at [param distance]: 0 at/past [member near_distance],
## 1 at/inside [member full_distance]. INF (∅ enemy) = 0.
func get_nearness(distance: float) -> float:
	if is_inf(distance):
		return 0.0
	return clampf(inverse_lerp(near_distance, full_distance, distance), 0.0, 1.0)


## Damage effect strength 0 to 1 for [param amount] sanity lost in one hit.
func get_damage_strength(amount: float) -> float:
	return clampf(amount / full_damage, 0.0, 1.0)
