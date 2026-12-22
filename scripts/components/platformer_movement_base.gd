# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Platformer movement, extend it + implement abstract functions for 2D/3D. Values come from [MovementProfile].
## State chart picks active state, this does physics for it + sends events back.
@abstract
class_name PlatformerMovementBase
extends Component

## Idle/walk/run/push/crouch.
signal ground_motion_changed(motion: StringName)
## jump_count = jumps used this airtime, 1 for first.
signal jumped(jump_count: int)
## Instead of [signal jumped].
signal wall_jumped
## motion = ground motion at moment of landing.
signal landed(motion: StringName)
signal started_falling
signal wall_slid
## Wall slide ended by losing wall, not by landing/wall jump.
signal fell_from_wall
signal dashed
signal flipped(new_facing_x: float)

@export var locks_during_interact: bool = true
@export var default_facing_right: bool = true

var profile: MovementProfile
var input_component: InputComponent
var interaction_component: InteractionComponent
var state_chart: StateChart
## Last non-zero horizontal input: -1 left, 1 right.
var facing: float

var _empty_frame: InputFrame = InputFrame.new()
# post-move check is stale afterwards ∴ skipped
var _has_sent_transition: bool = false
var _was_grounded_before_move: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _jumps_used: int = 0
var _current_motion: StringName = Animations.IDLE
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dashes_used: int = 0
var _dash_direction: Vector2 = Vector2.RIGHT
var _wall_jump_lock_timer: float = 0.0
# ZERO after landing
var _last_wall_jump_normal: Vector2 = Vector2.ZERO
var _was_falling: bool = false
# only for GameLog ∴ held direction is logged once
var _logged_input_direction: Vector2i = Vector2i.ZERO

var _ground_state: StateChartState
var _air_state: StateChartState
var _wall_slide_state: StateChartState
var _dash_state: StateChartState
var _crouch_state: StateChartState


#region Abstract
# horizontal vectors in world space (x/z in 3D), vertical values along up
@abstract func _get_gravity_magnitude() -> float


@abstract func _get_movement_input(frame: InputFrame) -> Vector2


@abstract func _convert_input_direction_to_world(direction: Vector2) -> Vector2


@abstract func _get_default_dash_direction() -> Vector2


@abstract func _get_horizontal_velocity() -> Vector2


@abstract func _set_horizontal_velocity(value: Vector2) -> void


@abstract func _get_vertical_velocity() -> float


@abstract func _set_vertical_velocity(value: float) -> void


@abstract func _get_wall_normal() -> Vector2


@abstract func _move_and_slide() -> void


@abstract func _is_on_floor() -> bool


@abstract func _is_on_wall() -> bool


@abstract func _is_on_wall_only() -> bool


@abstract func _is_on_ceiling() -> bool


@abstract func _set_collision_shape_crouched(crouched: bool) -> void


@abstract func _has_room_to_stand() -> bool
#endregion


#region Pure math
# static ∴ tests can call these w/o body/scene

## Accelerates toward world_direction * target_speed.
static func get_accelerated_horizontal_velocity(
	velocity: Vector2,
	world_direction: Vector2,
	target_speed: float,
	movement_profile: MovementProfile,
	delta: float,
) -> Vector2:
	var is_turning: bool = not velocity.is_zero_approx() and velocity.dot(world_direction) < 0.0
	var acceleration: float = movement_profile.turn_acceleration if is_turning else movement_profile.move_acceleration
	return velocity.move_toward(world_direction * target_speed, acceleration * delta)


## Upward speed that reaches [member MovementProfile.jump_height].
## base_gravity = rise gravity when [member MovementProfile.jump_gravity] is 0.
static func get_jump_velocity(movement_profile: MovementProfile, is_running: bool, base_gravity: float) -> float:
	var height: float = movement_profile.jump_height * (
		movement_profile.running_jump_height_multiplier if is_running else 1.0
	)
	var rise_gravity: float = movement_profile.jump_gravity if movement_profile.jump_gravity > 0.0 else base_gravity
	# v = sqrt(2 * g * h)
	return sqrt(2.0 * rise_gravity * height)


## Horizontal velocity after ground jump, closer to run speed = bigger boost.
static func get_momentum_jump_velocity(velocity: Vector2, movement_profile: MovementProfile) -> Vector2:
	var speed_ratio: float = clampf(velocity.length() / movement_profile.run_speed, 0.0, 1.0)
	return velocity * lerpf(1.0, movement_profile.momentum_jump_distance_multiplier, speed_ratio)


## Apex hang included.
static func get_air_vertical_velocity(
	vertical: float,
	movement_profile: MovementProfile,
	base_gravity: float,
	delta: float,
) -> float:
	# rise gravity only while going up ∴ jump height + fall speed tune separately
	var gravity: float = (
		movement_profile.jump_gravity
		if (movement_profile.jump_gravity > 0.0 and vertical > 0.0)
		else base_gravity + movement_profile.fall_gravity_offset
	)
	if absf(vertical) < movement_profile.apex_hang_threshold:
		gravity *= movement_profile.apex_hang_gravity_multiplier
	return maxf(vertical - gravity * delta, -movement_profile.max_fall_speed)


static func get_wall_slide_vertical_velocity(
	vertical: float,
	movement_profile: MovementProfile,
	base_gravity: float,
	delta: float,
) -> float:
	var gravity: float = base_gravity + movement_profile.fall_gravity_offset
	return maxf(vertical - gravity * delta, -movement_profile.wall_slide_speed)


## last_wall_jump_normal = ZERO when ∅ was jumped off this airtime.
static func can_wall_jump_off(
	movement_profile: MovementProfile,
	last_wall_jump_normal: Vector2,
	wall_normal: Vector2,
) -> bool:
	if not movement_profile.wall_jump_enabled:
		return false
	if movement_profile.wall_contact_refills_jumps:
		return true
	# w/o refill wall jumps are free ∴ same wall twice in row is blocked, else you climb it forever
	# walls facing same way count as same wall
	return last_wall_jump_normal.dot(wall_normal) < 0.9
#endregion


#region Lifecycle
# state chart runs active state physics first (priority 0) > this (priority 1)
func _physics_process(delta: float) -> void:
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer -= delta
	if _wall_jump_lock_timer > 0.0:
		_wall_jump_lock_timer -= delta
	_was_grounded_before_move = _is_on_floor()
	_move_and_slide()
	if not _has_sent_transition:
		_run_active_state_post_move_check()
	_has_sent_transition = false


func _on_ready() -> void:
	process_physics_priority = 1
	facing = 1.0 if default_facing_right else -1.0
	# _on_setup reports it
	if not state_chart:
		return
	state_chart.process_physics_priority = 0
	_ground_state = _find_state_chart_state(&"Ground")
	_air_state = _find_state_chart_state(&"Air")
	_wall_slide_state = _find_state_chart_state(&"WallSlide")
	_dash_state = _find_state_chart_state(&"Dash")
	_crouch_state = _find_state_chart_state(&"Crouch")
	if not (_ground_state and _air_state and _wall_slide_state and _dash_state and _crouch_state):
		return
	_ground_state.state_physics_processing.connect(_on_ground_state_physics_processing)
	_air_state.state_physics_processing.connect(_on_air_state_physics_processing)
	_wall_slide_state.state_entered.connect(_on_wall_slide_state_entered)
	_wall_slide_state.state_physics_processing.connect(_on_wall_slide_state_physics_processing)
	_dash_state.state_entered.connect(_on_dash_state_entered)
	_dash_state.state_physics_processing.connect(_on_dash_state_physics_processing)
	_crouch_state.state_entered.connect(_on_crouch_state_entered)
	_crouch_state.state_physics_processing.connect(_on_crouch_state_physics_processing)
	_crouch_state.state_exited.connect(_on_crouch_state_exited)


func _on_setup() -> void:
	var dependencies: Dictionary = {
		"profile": profile,
		"input_component": input_component,
		"state_chart": state_chart,
		"Ground state": _ground_state,
		"Air state": _air_state,
		"WallSlide state": _wall_slide_state,
		"Dash state": _dash_state,
		"Crouch state": _crouch_state,
	}
	if not _require_dependencies(dependencies):
		_disable_movement()
		return

	_check_state_chart_events()
#endregion


#region Helpers
# by name ∵ all states share 1 addon type
func _find_state_chart_state(state_name: StringName) -> StateChartState:
	return state_chart.find_child(state_name, true, false) as StateChartState


# state chart too ∴ no state handler runs on missing dependencies
func _disable_movement() -> void:
	set_physics_process(false)
	if state_chart:
		state_chart.process_mode = Node.PROCESS_MODE_DISABLED


# typo in transition only shows as move that never happens ∴ checked on load
# empty event = automatic transition, allowed
func _check_state_chart_events() -> void:
	var state_events_script: Script = StateEvents
	var known_events: Array = state_events_script.get_script_constant_map().values()
	for node: Node in state_chart.find_children("*", "", true, false):
		var transition: Transition = node as Transition
		if transition and transition.event != &"" and transition.event not in known_events:
			Log.error(
				"%s: transition %s sends \"%s\", not in StateEvents"
				% [name, state_chart.get_path_to(transition), transition.event],
			)


# empty while locked
func _get_input_frame() -> InputFrame:
	if locks_during_interact and interaction_component and interaction_component.is_locked:
		return _empty_frame
	return input_component.get_frame()


func _run_active_state_post_move_check() -> void:
	if _ground_state.active:
		_run_ground_post_move_check()
	elif _air_state.active:
		_run_air_post_move_check()
	elif _wall_slide_state.active:
		_run_wall_slide_post_move_check()
	elif _dash_state.active:
		_run_dash_post_move_check()
	elif _crouch_state.active:
		_run_crouch_post_move_check()


func _get_current_movement_input() -> Vector2:
	return _get_movement_input(_get_input_frame()).limit_length(1.0)


func _send_state_chart_event(event: StringName) -> void:
	_has_sent_transition = true
	state_chart.send_event(event)


func _is_pushing_into_wall(input_direction: Vector2) -> bool:
	if input_direction.is_zero_approx():
		return false
	return _convert_input_direction_to_world(input_direction).dot(-_get_wall_normal()) > 0.0


func _apply_horizontal_movement(
	delta: float,
	input_direction: Vector2,
	is_running: bool,
	speed_multiplier: float = 1.0,
) -> void:
	var input_sign: Vector2i = Vector2i(input_direction.sign())
	if input_sign != _logged_input_direction:
		_logged_input_direction = input_sign
		GameLog.write(&"movement", "input", input_sign)
	# input away from wall ends lock early, holding into wall keeps it
	# ∴ slow switch to other wall doesnt pull back to same one
	if _wall_jump_lock_timer > 0.0:
		if _convert_input_direction_to_world(input_direction).dot(_last_wall_jump_normal) <= 0.0:
			return
		_wall_jump_lock_timer = 0.0
	var horizontal_velocity: Vector2 = _get_horizontal_velocity()

	if input_direction.is_zero_approx():
		_set_horizontal_velocity(
			horizontal_velocity.move_toward(Vector2.ZERO, profile.move_friction * delta)
		)
		return

	var direction: Vector2 = _convert_input_direction_to_world(input_direction)
	var target_speed: float = (profile.run_speed if is_running else profile.move_speed) * speed_multiplier
	_set_horizontal_velocity(
		get_accelerated_horizontal_velocity(horizontal_velocity, direction, target_speed, profile, delta)
	)
	_update_facing(input_direction)


func _update_facing(input_direction: Vector2) -> void:
	if is_zero_approx(input_direction.x):
		return
	var new_facing_x: float = signf(input_direction.x)
	if new_facing_x != facing:
		facing = new_facing_x
		flipped.emit(new_facing_x)


func _update_current_motion(on_ground: bool, input_direction: Vector2, is_running: bool) -> void:
	var motion: StringName
	if not input_direction.is_zero_approx() and _is_on_wall():
		motion = Animations.PUSH
	elif is_running and not input_direction.is_zero_approx():
		motion = Animations.RUN
	elif not input_direction.is_zero_approx():
		motion = Animations.WALK
	else:
		motion = Animations.IDLE
	_set_current_motion(motion, on_ground)


func _set_current_motion(motion: StringName, on_ground: bool) -> void:
	if motion == _current_motion:
		return
	_current_motion = motion
	# tracked in air too ∴ landing reports right motion
	if on_ground:
		GameLog.write(&"movement", str(motion))
		ground_motion_changed.emit(motion)


func _update_jump_buffer(delta: float) -> void:
	if _get_input_frame().jump_pressed:
		_jump_buffer_timer = profile.jump_buffer_time
	else:
		_jump_buffer_timer -= delta


func _try_jump(is_running: bool, is_wall_jump: bool = false) -> bool:
	# wall jump needs no spare jump
	var can_jump: bool = is_wall_jump or _coyote_timer > 0.0 or _jumps_used < profile.max_jumps
	if _jump_buffer_timer <= 0.0 or not can_jump:
		return false

	_set_vertical_velocity(get_jump_velocity(profile, is_running, _get_gravity_magnitude()))

	if is_wall_jump:
		_last_wall_jump_normal = _get_wall_normal()
		_set_horizontal_velocity(_last_wall_jump_normal * profile.wall_jump_push_speed)
		_wall_jump_lock_timer = profile.wall_jump_lock_duration
	else:
		_set_horizontal_velocity(get_momentum_jump_velocity(_get_horizontal_velocity(), profile))

	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	if not is_wall_jump:
		_jumps_used += 1
	_was_falling = false

	if is_wall_jump:
		GameLog.write(&"movement", "wall jump")
		wall_jumped.emit()
	else:
		GameLog.write(&"movement", "jump", _jumps_used)
		jumped.emit(_jumps_used)
	return true


func _should_start_dash() -> bool:
	if _dash_cooldown_timer > 0.0 or _dashes_used >= profile.max_dashes:
		return false
	return _get_input_frame().dash_pressed


# whatever state landing came from
func _handle_landing() -> void:
	_dashes_used = 0
	_jumps_used = 0
	_last_wall_jump_normal = Vector2.ZERO
	_was_falling = false
	# ∅ ground_motion_changed here: landed carries motion, emitting it would replace landing animation same frame
	GameLog.write(&"movement", "landed", str(_current_motion))
	landed.emit(_current_motion)
	_send_state_chart_event(StateEvents.LAND)
#endregion


#region Ground
func _on_ground_state_physics_processing(delta: float) -> void:
	var frame: InputFrame = _get_input_frame()

	_coyote_timer = profile.coyote_time
	_update_jump_buffer(delta)

	if profile.can_dash_on_ground and _should_start_dash():
		_send_state_chart_event(StateEvents.DASH)
		return

	if frame.crouch:
		_send_state_chart_event(StateEvents.CROUCH)
		return

	_apply_horizontal_movement(delta, _get_current_movement_input(), frame.run)

	if _try_jump(frame.run):
		_send_state_chart_event(StateEvents.JUMP)


func _run_ground_post_move_check() -> void:
	_update_current_motion(true, _get_current_movement_input(), _get_input_frame().run)
	if not _is_on_floor():
		_send_state_chart_event(StateEvents.FALL)
#endregion


#region Air
func _on_air_state_physics_processing(delta: float) -> void:
	if _should_start_dash():
		_send_state_chart_event(StateEvents.DASH)
		return

	var vertical: float = get_air_vertical_velocity(_get_vertical_velocity(), profile, _get_gravity_magnitude(), delta)

	if _is_on_ceiling() and vertical > 0.0:
		vertical = 0.0

	if vertical < 0.0 and not _was_falling:
		_was_falling = true
		GameLog.write(&"movement", "falling")
		started_falling.emit()
	elif vertical >= 0.0:
		_was_falling = false

	_coyote_timer -= delta
	# walking off ledge spends ground jump after grace time, air jumps stay
	if _coyote_timer <= 0.0 and _jumps_used == 0:
		_jumps_used = 1
	_update_jump_buffer(delta)

	if _get_input_frame().jump_released and vertical > 0.0:
		vertical *= profile.jump_cut_multiplier
	_set_vertical_velocity(vertical)

	_apply_horizontal_movement(delta, _get_current_movement_input(), false)
	_try_jump(false)


func _run_air_post_move_check() -> void:
	var input_direction: Vector2 = _get_current_movement_input()
	_update_current_motion(false, input_direction, false)

	if not _was_grounded_before_move and _is_on_floor():
		_handle_landing()
		return

	if _is_on_wall_only() and _is_pushing_into_wall(input_direction):
		_send_state_chart_event(StateEvents.WALL_SLIDE)
#endregion


#region Wall slide
func _on_wall_slide_state_entered() -> void:
	# buffer kept ∴ jump pressed just before touching wall still wall jumps
	_was_falling = false
	GameLog.write(&"movement", "wall slide")
	wall_slid.emit()
	if profile.wall_contact_refills_jumps:
		_jumps_used = 0
		_coyote_timer = profile.coyote_time


func _on_wall_slide_state_physics_processing(delta: float) -> void:
	_set_vertical_velocity(
		get_wall_slide_vertical_velocity(_get_vertical_velocity(), profile, _get_gravity_magnitude(), delta)
	)
	_update_jump_buffer(delta)

	if can_wall_jump_off(profile, _last_wall_jump_normal, _get_wall_normal()) and _try_jump(false, true):
		_send_state_chart_event(StateEvents.JUMP)
		return

	_apply_horizontal_movement(delta, _get_current_movement_input(), false)


func _run_wall_slide_post_move_check() -> void:
	if not _was_grounded_before_move and _is_on_floor():
		_handle_landing()
		return

	if not _is_on_wall():
		_send_state_chart_event(StateEvents.FALL)
		GameLog.write(&"movement", "fell from wall")
		fell_from_wall.emit()
#endregion


#region Dash
func _on_dash_state_entered() -> void:
	_dash_timer = profile.dash_duration
	_dash_cooldown_timer = profile.dash_cooldown
	_dashes_used += 1
	_was_falling = false

	var direction: Vector2 = _convert_input_direction_to_world(_get_current_movement_input())
	_dash_direction = direction.normalized() if not direction.is_zero_approx() else _get_default_dash_direction()
	GameLog.write(&"movement", "dash", _dash_direction)
	dashed.emit()


func _on_dash_state_physics_processing(delta: float) -> void:
	_set_horizontal_velocity(_dash_direction * profile.dash_speed)
	_set_vertical_velocity(0.0)
	_dash_timer -= delta


func _run_dash_post_move_check() -> void:
	if _dash_timer > 0.0:
		return

	if _is_on_floor():
		_update_current_motion(true, _get_current_movement_input(), _get_input_frame().run)
		_handle_landing()
	else:
		# dash entry cleared _was_falling ∴ next air frame emits started_falling
		_send_state_chart_event(StateEvents.FALL)
#endregion


#region Crouch
func _on_crouch_state_entered() -> void:
	_set_collision_shape_crouched(true)


func _on_crouch_state_physics_processing(delta: float) -> void:
	_apply_horizontal_movement(delta, _get_current_movement_input(), false, profile.crouch_speed_multiplier)
	_set_vertical_velocity(minf(_get_vertical_velocity(), 0.0) - _get_gravity_magnitude() * delta)


func _run_crouch_post_move_check() -> void:
	var is_moving: bool = not _get_current_movement_input().is_zero_approx()
	_set_current_motion(Animations.CROUCH_WALK if is_moving else Animations.CROUCH_IDLE, true)

	if not _is_on_floor():
		_send_state_chart_event(StateEvents.FALL)
		return
	if _get_input_frame().crouch:
		return
	if profile.crouch_until_room_to_stand and not _has_room_to_stand():
		return
	_send_state_chart_event(StateEvents.CROUCH_END)


func _on_crouch_state_exited() -> void:
	_set_collision_shape_crouched(false)
#endregion
