# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [PlatformerMovementBase]. Speeds = units /second, accelerations = units /second squared, times = seconds.
class_name MovementProfile
extends Profile

@export_group("Movement")
@export var move_speed: float = 7.5
@export var run_speed: float = 12.5
## Toward walk/run speed.
@export var move_acceleration: float = 120.0
## Instead of move_acceleration when reversing direction.
@export var turn_acceleration: float = 360.0
## W/o input.
@export var move_friction: float = 120.0

@export_group("Jump")
## Of standing jump.
@export var jump_height: float = 2.0
## Gravity while rising. <= 0 uses world gravity.
@export var jump_gravity: float = 10.0
## Can still jump this long after leaving ground.
@export_range(0.0, 1.0, 0.02) var coyote_time: float = 0.1
## Jump pressed this long before landing still counts.
@export_range(0.0, 1.0, 0.01) var jump_buffer_time: float = 0.1
## Per airtime, ground jump included.
@export_range(1, 10, 1) var max_jumps: int = 1
## Vertical velocity multiplier when jump is released while rising. Lower = shorter hop.
@export_range(0.0, 1.0, 0.05) var jump_cut_multiplier: float = 0.5
## jump_height multiplier when jumping while running.
@export_range(0.0, 3.0, 0.05) var running_jump_height_multiplier: float = 1.5
## Horizontal, at full run speed. Scales down w/ speed.
@export_range(0.0, 3.0, 0.05) var momentum_jump_distance_multiplier: float = 1.5

@export_group("Fall")
@export var max_fall_speed: float = 30.0
## Added to world gravity while falling.
@export var fall_gravity_offset: float = 0.0
## Hang time = vertical speed below this.
## Keep it well under jump launch speed (≈10 for default jump), else it covers whole jump.
@export var apex_hang_threshold: float = 1.5
## During hang time.
@export_range(0.0, 1.0, 0.05) var apex_hang_gravity_multiplier: float = 0.5

@export_group("Wall")
## Off = wall slide only.
@export var wall_jump_enabled: bool = true
## Off = wall jumps are free but air jumps stay spent,
## + same wall cannot be wall jumped twice in row before landing.
@export var wall_contact_refills_jumps: bool = false
## Fall speed cap.
@export var wall_slide_speed: float = 4.0
## Horizontal, away from wall.
@export var wall_jump_push_speed: float = 10.0
## Horizontal input is ignored this long after wall jump, ends early on input away from wall
## ∴ holding into wall doesnt pull back to it.
@export_range(0.0, 1.0, 0.01) var wall_jump_lock_duration: float = 0.3

@export_group("Dash")
@export var can_dash_on_ground: bool = false
@export var dash_speed: float = 35.0
@export_range(0.0, 1.0, 0.01) var dash_duration: float = 0.3
## From dash start until next one.
@export_range(0.0, 5.0, 0.01) var dash_cooldown: float = 0.75
## Per airtime.
@export_range(0, 10, 1) var max_dashes: int = 0

@export_group("Crouch")
## Shape height multiplier, bottom stays at feet.
## Capsule never gets shorter than its two caps (2 × crouched radius).
@export_range(0.0, 1.0, 0.01) var crouch_collision_scale: float = 0.5
## Capsule radius multiplier, lower lets capsule get shorter.
@export_range(0.1, 1.0, 0.01) var crouch_radius_scale: float = 0.5
@export_range(0.0, 1.0, 0.05) var crouch_speed_multiplier: float = 0.5
## Off = stand up at once, even inside ceiling.
@export var crouch_until_room_to_stand: bool = true
