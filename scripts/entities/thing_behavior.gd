# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base for node that drives its [Node3D] parent from player state. Not [Component] ∵ it sits on world things.
## Missing parent/player/api = 1 error, processing off + _on_behavior_ready never runs.
class_name ThingBehavior
extends Node

var _parent: Node3D
var _player: Node3D
var _api: PlayerApi


## Front = +Z, is_turned_away = back faces target. ∅ while target is straight above/below node.
static func face_horizontally(node: Node3D, target_position: Vector3, is_turned_away: bool = false) -> void:
	var to_target: Vector3 = target_position - node.global_position
	to_target.y = 0.0
	# look_at errors on own position
	if to_target.is_zero_approx():
		return
	node.look_at(node.global_position + (-to_target if is_turned_away else to_target), Vector3.UP, true)


func _ready() -> void:
	_parent = get_parent() as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	_player = _api.body as Node3D if _api else null
	if not _parent or not _player or not _api:
		Log.error("%s: needs Node3D parent + 3D player in scene" % name)
		set_process(false)
		set_physics_process(false)
		return
	_on_behavior_ready()


## Parent, player + api are set. Check own needs here.
func _on_behavior_ready() -> void:
	pass
