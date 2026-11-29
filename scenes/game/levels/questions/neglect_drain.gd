# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sanity answer (FDD: make it unplayable if player ignores everything?): after [member grace_time]
## w/o locking interaction (talk, read, pick) extra drain grows by [member growth_per_second] each second,
## no cap ∴ ignoring world ends at sanity 0. Any locking interaction resets it.
## @experimental: Prototype for FDD questions, see questions rooms.
class_name NeglectDrain
extends Node

## Seconds w/o interaction before drain starts growing.
@export var grace_time: float = 20.0
## Drain /second added every second after [member grace_time].
@export var growth_per_second: float = 0.1

var _sanity: SanityComponent
var _idle_time: float = 0.0
var _extra_drain: float = 0.0


func _ready() -> void:
	var player: Node = get_tree().get_first_node_in_group(PlayerApi.GROUP)
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	var interaction: InteractionComponent = Component.find_descendant_of_type(player, InteractionComponent) as InteractionComponent if player else null
	if not api or not api.sanity or not interaction:
		Log.error("%s: needs player w/ SanityComponent + InteractionComponent in scene" % name)
		set_physics_process(false)
		return
	_sanity = api.sanity
	interaction.interact_started.connect(_on_interact_started)


func _physics_process(delta: float) -> void:
	_idle_time += delta
	if _idle_time >= grace_time:
		_set_extra_drain(_extra_drain + growth_per_second * delta)


func _exit_tree() -> void:
	# player can leave tree first on level change
	if is_instance_valid(_sanity):
		_set_extra_drain(0.0)


func _on_interact_started() -> void:
	_idle_time = 0.0
	_set_extra_drain(0.0)


# only own share ∴ sanity areas adding drain at same time stay right
func _set_extra_drain(value: float) -> void:
	_sanity.drain_per_second += value - _extra_drain
	_extra_drain = value
