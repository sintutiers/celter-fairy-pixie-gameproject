# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Camera answer (FDD: camera changes per zone or low sanity?): inside, [member camera] takes over w/
## own angle + distance, level camera again on exit. Low sanity side = fov, see [SanityVisualsComponent].
## Level camera needs priority >= 1, [member camera] sits at 0 outside.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), like [SanityArea].
## @experimental: Prototype for FDD questions, in showcase 18_Seeing.
class_name CameraZone
extends Area3D

## Follows player while inside.
@export var camera: PhantomCamera3D
## Priority while player is inside.
@export var active_priority: int = 10

var _player: Node3D


func _ready() -> void:
	if collision_mask & SanityArea.PLAYER_LAYER == 0:
		Log.error("%s: collision_mask misses player layer 2, player never enters" % name)
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	if not camera or not _player:
		Log.error("%s: needs camera + 3D player in scene" % name)
		return
	camera.follow_target = _player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body == _player:
		camera.set_priority(active_priority)


func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		camera.set_priority(0)
