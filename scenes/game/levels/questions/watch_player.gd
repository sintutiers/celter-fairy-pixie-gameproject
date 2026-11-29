# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Turns parent (head) to face player every frame, level, front = +Z.
## Ignores body ∴ head turns all the way round when [OpinionBehavior] turns body away.
## @experimental: Prototype for FDD questions, see questions rooms.
class_name WatchPlayer
extends Node

var _head: Node3D
var _player: Node3D


func _ready() -> void:
	_head = get_parent() as Node3D
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	if not _head or not _player:
		Log.error("%s: needs Node3D parent + 3D player in scene" % name)
		set_process(false)


func _process(_delta: float) -> void:
	var target: Vector3 = _player.global_position
	target.y = _head.global_position.y
	# look_at errors on own position
	if _head.global_position.is_equal_approx(target):
		return
	_head.look_at(target, Vector3.UP, true)
