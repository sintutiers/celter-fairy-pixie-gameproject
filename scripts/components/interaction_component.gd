# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Runs closest [InteractableThing] in range on interact press.
## [member InteractableThing.auto] things run once when player walks in, again after re-entering.
## [member InteractableThing.locks_player] locks until interaction is done, ∅ other starts meanwhile.
class_name InteractionComponent
extends Component

signal interact_started
signal interact_ended
## Null = ∅ in reach/locked/disabled.
signal nearest_interactable_changed(thing: InteractableThing)

## Metres, added to every thing zone ∴ reach = zone radius + this, auto things trigger earlier too.
const SENSOR_RADIUS: float = 0.75

var input_component: InputComponent
var body: Node3D
var api: PlayerApi

## Change emits interact_started/interact_ended.
var is_locked: bool = false:
	set(value):
		if value == is_locked:
			return
		is_locked = value
		if is_locked:
			interact_started.emit()
		else:
			interact_ended.emit()
## Turned off by [MovementRecorder] ∵ dialogue input is not in [InputFrame] ∴ replay would stand in open dialogue.
var is_enabled: bool = true
## What interact press would run, updated /physics frame. Skips auto + disabled things, null while locked/disabled.
var nearest_interactable: InteractableThing:
	get:
		# freed thing stays here until next physics frame
		return nearest_interactable if is_instance_valid(nearest_interactable) else null
	set(value):
		if value == nearest_interactable:
			return
		nearest_interactable = value
		nearest_interactable_changed.emit(value)

var _is_busy: bool = false
var _sensor: Area3D


func _physics_process(_delta: float) -> void:
	# sensor is made in deferred _on_setup
	if not _sensor:
		return
	nearest_interactable = _find_nearest_interactable() if is_enabled and not is_locked else null
	if nearest_interactable and not _is_busy and input_component.get_frame().interact_pressed:
		await execute_interaction_with_thing(nearest_interactable)


func _on_setup() -> void:
	if not _require_dependencies({ "body": body, "input_component": input_component, "api": api }):
		set_physics_process(false)
		return
	_add_interaction_sensor()


# child of body ∵ plain Node has no transform to follow
func _add_interaction_sensor() -> void:
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = SENSOR_RADIUS
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	_sensor = Area3D.new()
	_sensor.name = "InteractionSensor"
	_sensor.collision_layer = 0
	_sensor.collision_mask = InteractableThing.ZONE_LAYER
	_sensor.monitorable = false
	_sensor.add_child(collision)
	_sensor.area_entered.connect(_on_interaction_zone_entered)
	body.add_child(_sensor)


#region Interaction
## Like interact press, for things that come to player (debt called in, cutscene on walk in). ∅ while disabled/locked/busy.
func execute_interaction_with_thing(target: InteractableThing) -> void:
	if not is_enabled or is_locked or _is_busy:
		return
	_is_busy = true
	is_locked = target.locks_player
	await target.execute_interaction_for_actor(api)
	await _unlock_after_last_press()
	_is_busy = false


## For dialogue ∅ thing started, e.g. [SanityZeroRule] waking player.
func lock_until_dialogue_ended() -> void:
	is_locked = true
	await DialogueManager.dialogue_ended
	await _unlock_after_last_press()


# press that closed dialogue can still be latched ∴ would start interaction
func _unlock_after_last_press() -> void:
	for _frame: int in 2:
		# out of tree = interaction changed level (door)
		if not is_inside_tree():
			break
		await get_tree().physics_frame
	is_locked = false


func _find_nearest_interactable() -> InteractableThing:
	var closest: InteractableThing = null
	var closest_distance_squared: float = INF
	var origin: Vector3 = body.global_position
	for zone: Area3D in _sensor.get_overlapping_areas():
		var thing: InteractableThing = InteractableThing.get_interactable_from_zone(zone)
		if not thing or not thing.enabled or thing.auto:
			continue
		var distance_squared: float = origin.distance_squared_to(thing.global_position)
		if distance_squared < closest_distance_squared:
			closest_distance_squared = distance_squared
			closest = thing
	return closest


func _on_interaction_zone_entered(zone: Area3D) -> void:
	if not is_enabled or is_locked:
		return
	var thing: InteractableThing = InteractableThing.get_interactable_from_zone(zone)
	if not thing or not thing.enabled or not thing.auto:
		return
	if thing.dialogue:
		await execute_interaction_with_thing(thing)
	else:
		# never locks/waits ∴ 2 pickups at once both count
		await thing.execute_interaction_for_actor(api)
#endregion
