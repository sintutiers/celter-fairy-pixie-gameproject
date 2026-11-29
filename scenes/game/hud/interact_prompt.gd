# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Interact key over thing interact press would run, see [method InteractionComponent.find_nearest_interactable].
## At/below [member lying_zone] it lies now + then: shows over empty air next to player
## + hides over real thing ∴ low sanity prompt cant be trusted. HUD widget, works alone.
## Key read on ready from [InputMap], remap shows after level reload.
## @experimental: Placeholder look until art direction is decided.
class_name InteractPrompt
extends Label

const INTERACT_ACTION: StringName = &"interact"

## Sanity zone ([member SanityComponent.zone]) at/below which prompt lies. 0 = only lowest.
@export var lying_zone: int = 0
## Chance to start/stop lying, checked every [member lie_check_interval].
@export_range(0.0, 1.0, 0.05) var lie_chance: float = 0.3
## Seconds between lie checks.
@export var lie_check_interval: float = 1.5
## How far from player fake prompt shows, in metres.
@export var lie_distance: float = 2.5
## Height above thing origin, in metres.
@export var height: float = 0.8

var _api: PlayerApi
var _interaction: InteractionComponent
var _player: Node3D
var _is_lying: bool = false
var _lie_offset: Vector3
var _lie_timer: float = 0.0


func _ready() -> void:
	hide()
	# player made its api in _enter_tree, which runs before any _ready, see PlayerSpawner
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	_interaction = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	if not _interaction or not _api.sanity:
		Log.error("%s: no 3D player with InteractionComponent + SanityComponent in scene" % name)
		set_process(false)
		return
	var event: InputEvent = InputEventHelper.get_action_device_event(INTERACT_ACTION, InputEventHelper.DEVICE_KEYBOARD)
	text = InputEventHelper.get_text(event)


func _process(delta: float) -> void:
	_update_prompt_lying(delta)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera or _interaction.is_locked or not _interaction.is_enabled:
		hide()
		return
	var target: InteractableThing = _interaction.find_nearest_interactable()
	var world_position: Vector3
	if _is_lying:
		world_position = _player.global_position + _lie_offset
	elif target:
		world_position = target.global_position + Vector3.UP * height
	else:
		hide()
		return
	visible = not camera.is_position_behind(world_position)
	position = camera.unproject_position(world_position) - size / 2.0


func _update_prompt_lying(delta: float) -> void:
	if _api.sanity.zone > lying_zone:
		_is_lying = false
		return
	_lie_timer -= delta
	if _lie_timer > 0.0:
		return
	_lie_timer = lie_check_interval
	if randf() >= lie_chance:
		return
	_is_lying = not _is_lying
	# new empty spot each lie, beside player at head height
	var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_lie_offset = direction * lie_distance + Vector3.UP * height
