# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Camera answer (FDD: camera changes per zone or low sanity?): inside, camera takes over w/
## own angle + distance, level camera again on exit. Low sanity side = fov, see [SanityVisualsComponent].
## Level camera needs priority >= 1, camera sits at 0 outside.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
## @experimental: Prototype for FDD questions, in showcase 18_Seeing.
class_name CameraZone
extends PlayerZone

## Follows player while inside.
@export var camera: PhantomCamera3D
@export var active_priority: int = 10

var _player: Node3D


func _ready() -> void:
	super()
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	_player = api.body as Node3D if api else null
	if not camera or not _player:
		Log.error("%s: needs camera + 3D player in scene" % name)
		return
	camera.follow_target = _player


func _on_player_entered(body: Node3D, _api: PlayerApi) -> void:
	if body == _player:
		camera.set_priority(active_priority)


func _on_player_exited(body: Node3D, _api: PlayerApi) -> void:
	if body == _player:
		camera.set_priority(0)
