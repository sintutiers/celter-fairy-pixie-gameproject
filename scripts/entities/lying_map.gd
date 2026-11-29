# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Map answer (FDD Map + Journal): board shows where player is as [member marker],
## [member room_rect] (world x/z) scaled onto [member board_size] (local x/y, board faces +z).
## At/below [member lying_zone] marker sits mirrored ∴ map lies.
## @experimental: Prototype for FDD questions, in showcase 18_Seeing.
class_name LyingMap
extends Node3D

## Part of world map covers: position = far left corner (min x, min z), size in metres.
@export var room_rect: Rect2 = Rect2(-15, -35, 30, 40)
## Board face size in metres.
@export var board_size: Vector2 = Vector2(3, 4)
## Moves over board face.
@export var marker: Node3D
## Highest sanity zone map lies in.
@export var lying_zone: int = 1

var _player: Node3D
var _api: PlayerApi


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _player or not _api.sanity or not marker:
		Log.error("%s: needs 3D player w/ SanityComponent + marker" % name)
		set_process(false)


# player moves every frame ∴ ∅ signal to wait for
func _process(_delta: float) -> void:
	var ratio: Vector2 = (Vector2(_player.global_position.x, _player.global_position.z) - room_rect.position) / room_rect.size
	ratio = ratio.clamp(Vector2.ZERO, Vector2.ONE)
	if _api.sanity.zone <= lying_zone:
		ratio.x = 1.0 - ratio.x
	# far side of room (min z) = top of board
	marker.position = Vector3((ratio.x - 0.5) * board_size.x, (0.5 - ratio.y) * board_size.y, 0.03)
