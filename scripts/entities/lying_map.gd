# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Board that shows where player is as marker, at/below lying_zone it sits mirrored ∴ map lies (FDD Map + Journal).
## @experimental: Prototype for FDD questions, in showcase 18_Seeing.
class_name LyingMap
extends Node3D

## World x/z it covers in metres: position = far left corner (min x, min z).
@export var room_rect: Rect2 = Rect2(-15, -35, 30, 40)
const DEFAULT_PROFILE_ID: String = "base:lying_map"
## ∅ = DEFAULT_PROFILE_ID.
@export var profile: LyingMapProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile
## Moves over board face, local x/y. Board faces +z.
@export var marker: Node3D

var _player: Node3D
var _api: PlayerApi


func _ready() -> void:
	_api = PlayerApi.find_local_player_api(get_tree())
	_player = _api.body as Node3D if _api else null
	if not _player or not _api.sanity or not marker:
		Log.error("%s: needs 3D player w/ SanityComponent + marker" % name)
		set_process(false)


func _process(_delta: float) -> void:
	var ratio: Vector2 = (Vector2(_player.global_position.x, _player.global_position.z) - room_rect.position) / room_rect.size
	ratio = ratio.clamp(Vector2.ZERO, Vector2.ONE)
	if _api.sanity.zone <= profile.lying_zone:
		ratio.x = 1.0 - ratio.x
	# far side of room (min z) = top of board
	marker.position = Vector3((ratio.x - 0.5) * profile.board_size.x, (0.5 - ratio.y) * profile.board_size.y, 0.03)
