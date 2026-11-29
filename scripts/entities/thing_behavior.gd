# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base for node that drives its [Node3D] parent from player state. Sits on world things, not on
## player body ∴ not [Component] + finds player itself, like HUD widgets.
## Finds parent, local 3D player + its [PlayerApi] in [method Node._ready], then runs
## [method _on_behavior_ready]. Missing one = 1 error, processing off + hook never runs.
class_name ThingBehavior
extends Node

var _parent: Node3D
var _player: Node3D
var _api: PlayerApi


## Turns [param node] to face [param target_position] on ground plane, front = +Z.
## [param is_turned_away] = back faces it. ∅ while target is straight above/below node.
static func face_horizontally(node: Node3D, target_position: Vector3, is_turned_away: bool = false) -> void:
	var to_target: Vector3 = target_position - node.global_position
	to_target.y = 0.0
	# look_at errors on own position
	if to_target.is_zero_approx():
		return
	node.look_at(node.global_position + (-to_target if is_turned_away else to_target), Vector3.UP, true)


func _ready() -> void:
	_parent = get_parent() as Node3D
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _parent or not _player or not _api:
		Log.error("%s: needs Node3D parent + 3D player in scene" % name)
		set_process(false)
		set_physics_process(false)
		return
	_on_behavior_ready()


## Runs once parent, player + api are found. Check own needs here. Does ∅ here.
func _on_behavior_ready() -> void:
	pass
