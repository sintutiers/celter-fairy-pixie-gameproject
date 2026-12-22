# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [ThreatFeedbackComponent]: what plays while enemies are near + when sanity takes hit.
## Each effect has own toggle ∴ look can be tried w/o losing its numbers.
class_name ThreatFeedbackProfile
extends Profile

@export_group("Nearness")
## Enemies join it themselves (e.g. [Wisp]).
@export var enemy_group: StringName = ThreatFeedbackComponent.ENEMY_GROUP_DEFAULT
## Effects start, in metres.
@export var near_distance: float = 10.0
## Effects are full, in metres.
@export var full_distance: float = 2.0
## Seconds ∴ effects dont jump when enemy dies.
@export var nearness_smoothing: float = 0.4

@export_group("Nearness Vignette")
@export var vignette_enabled: bool = true
## At full nearness.
@export_range(0.0, 1.0, 0.01) var vignette_strength: float = 0.6
@export var vignette_color: Color = Color(0.35, 0.0, 0.04, 1.0)
## Part that pulses on heartbeat, 0 = steady.
@export_range(0.0, 1.0, 0.01) var vignette_pulse: float = 0.4

@export_group("Nearness Heartbeat")
@export var heartbeat_enabled: bool = true
@export var heartbeat_sound: AudioStream
## At near distance (x) + full distance (y).
@export var heartbeat_bpm: Vector2 = Vector2(60.0, 140.0)
## At near distance (x) + full distance (y).
@export var heartbeat_volume_db: Vector2 = Vector2(-24.0, -4.0)
@export var heartbeat_bus: StringName = &"SFX"

@export_group("Nearness Camera")
## Camera sways + view narrows w/ nearness.
@export var camera_unease_enabled: bool = false
## Sway at full nearness, in metres.
@export var camera_unease_shake: float = 0.03
## At full nearness, < 1 = view closes in.
@export_range(0.5, 1.0, 0.01) var camera_unease_fov_scale: float = 0.92

@export_group("Nearness Rumble")
## Gamepad pulses on heartbeat.
@export var rumble_enabled: bool = false
## Weak (x) + strong (y) motor at full nearness, 0 to 1.
@export var rumble_strength: Vector2 = Vector2(0.15, 0.0)
## Seconds /pulse.
@export var rumble_time: float = 0.12

@export_group("Damage")
## Sanity lost in 1 hit that plays effects at full strength, smaller hits less.
@export var full_damage: float = 10.0

@export_group("Damage Meter Jolt")
## Meter shakes sideways + flashes, drawn by [SanityMeter].
@export var meter_jolt_enabled: bool = true
## At full damage, in pixels.
@export var meter_jolt_distance: float = 14.0
## Seconds.
@export var meter_jolt_time: float = 0.35
## Part of meter_jolt_distance /step, - = left. Last one 0 ∴ meter ends where it started.
@export var meter_jolt_steps: PackedFloat32Array = PackedFloat32Array([1.0, -0.7, 0.4, -0.2, 0.0])
## Bar tint at start, fades back to white.
@export var meter_jolt_color: Color = Color(1.0, 0.4, 0.4, 1.0)

@export_group("Damage Flash")
@export var flash_enabled: bool = false
@export var flash_color: Color = Color(0.8, 0.05, 0.05, 1.0)
## At full damage.
@export_range(0.0, 1.0, 0.01) var flash_strength: float = 0.35
## Seconds to fade.
@export var flash_time: float = 0.4

@export_group("Damage Camera Shake")
## Camera kicks + settles.
@export var damage_shake_enabled: bool = false
## At full damage, in metres.
@export var damage_shake_distance: float = 0.12
## Seconds to settle.
@export var damage_shake_time: float = 0.3

@export_group("Damage Sound")
@export var hit_sound_enabled: bool = true
@export var hit_sound: AudioStream
@export var hit_sound_bus: StringName = &"SFX"


## 0 at/past near_distance, 1 at/inside full_distance. INF (∅ enemy) = 0.
func get_nearness(distance: float) -> float:
	if is_inf(distance):
		return 0.0
	return clampf(inverse_lerp(near_distance, full_distance, distance), 0.0, 1.0)


## 0 to 1, amount = sanity lost in 1 hit.
func get_damage_strength(amount: float) -> float:
	return clampf(amount / full_damage, 0.0, 1.0)
