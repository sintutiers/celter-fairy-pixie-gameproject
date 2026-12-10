# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Finds closest [InteractableThing] in range + runs it on interact press.
## Things w/ [member InteractableThing.auto] run once when player walks into their
## radius (again after leaving + re-entering) + never lock.
## In range = inside thing zone: [Area3D] sensor on body scans
## [constant InteractableThing.ZONE_LAYER], see [method InteractableThing.get_interactable_from_zone].
## W/ [member InteractableThing.locks_player] lock lasts until [method InteractableThing.execute_interaction_for_actor]
## returns. ∅ new starts while one is running.
## Lock lives here, not in state chart. Movement + sanity react to
## interact_started + interact_ended.
## Dependencies (input_component, body, api) are injected by body.
class_name InteractionComponent
extends Component

## Emitted when locking interaction starts.
signal interact_started
## Emitted when locking interaction ends.
signal interact_ended

## Radius of player sensor in metres, added to every thing zone ∴ reach = zone radius + this.
## Auto things trigger this much earlier too.
const SENSOR_RADIUS: float = 0.75

var input_component: InputComponent
var body: Node3D
## Passed to [method InteractableThing.execute_interaction_for_actor].
var api: PlayerApi

var is_locked: bool = false
## False = interact presses + auto things do ∅. [MovementRecorder] turns it off
## ∵ dialogue input is not in [InputFrame] ∴ replay would stand in open dialogue.
var is_enabled: bool = true

var _is_busy: bool = false
var _sensor: Area3D


func _physics_process(_delta: float) -> void:
	# no sensor until _on_setup, which is deferred
	if not is_enabled or is_locked or _is_busy or not _sensor:
		return
	if input_component.get_frame().interact_pressed:
		await _interact_with_nearest_interactable()


func _on_setup() -> void:
	if not _require_dependencies({ "body": body, "input_component": input_component, "api": api }):
		set_physics_process(false)
		return
	_add_interaction_sensor()


# child of body, not this component: plain Node has no transform to follow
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
func _interact_with_nearest_interactable() -> void:
	var target: InteractableThing = find_nearest_interactable()
	if target:
		await execute_interaction_with_thing(target)


## Runs target for player like interact press, w/ lock when [member InteractableThing.locks_player].
## For things that come to player (debt called in). ∅ while disabled, locked/another interaction runs.
func execute_interaction_with_thing(target: InteractableThing) -> void:
	if not is_enabled or is_locked or _is_busy:
		return
	var locks: bool = target.locks_player
	_is_busy = true
	if locks:
		_set_interaction_locked(true)
	await target.execute_interaction_for_actor(api)
	# press that closed dialogue can still be latched, wait it out ∴ it doesnt restart interaction
	# out of tree = interaction changed level (door) ∴ ∅ to wait for + get_tree() is null
	for _frame: int in 2:
		if not is_inside_tree():
			break
		await get_tree().physics_frame
	if locks:
		_set_interaction_locked(false)
	_is_busy = false


## Closest press-to-interact thing in range = what interact press would run/null.
## Skips [member InteractableThing.auto] + disabled things.
func find_nearest_interactable() -> InteractableThing:
	# sensor is built in deferred _on_setup
	if not _sensor:
		return null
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
	if thing and thing.enabled and thing.auto:
		# auto things never lock ∴ waiting here blocks ∅
		await thing.execute_interaction_for_actor(api)
#endregion


#region Lock
func _set_interaction_locked(value: bool) -> void:
	is_locked = value
	if value:
		interact_started.emit()
	else:
		interact_ended.emit()
#endregion
