# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Parent exists only from [member min_zone] to [member max_zone] ([member SanityComponent.zone]).
## Outside: hidden + [constant Node.PROCESS_MODE_DISABLED] ∴ its bodies + areas leave physics
## ([member CollisionObject3D.disable_mode]): ∅ touch, ∅ interact, walls let player through.
## For things only low sanity sees (fake enemies + items) + things it takes away (false wall).
## @experimental: Prototype for FDD questions, see questions rooms.
class_name SanityZonePresence
extends Node

## Lowest zone parent exists in. 0 = lowest.
@export var min_zone: int = 0
## Highest zone parent exists in.
@export var max_zone: int = 1

var _parent: Node3D


func _ready() -> void:
	_parent = get_parent() as Node3D
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not _parent or not api or not api.sanity:
		Log.error("%s: needs Node3D parent + player w/ SanityComponent in scene" % name)
		return
	# disabled parent disables this too, signals still arrive
	api.sanity.zone_changed.connect(_on_sanity_zone_changed)
	# player sits before this in tree ∴ its zone is already loaded
	_on_sanity_zone_changed(api.sanity.zone)


func _on_sanity_zone_changed(zone: int) -> void:
	var exists: bool = zone >= min_zone and zone <= max_zone
	_parent.visible = exists
	# deferred: zone changes during physics step, bodies leave space after it
	_parent.set_deferred(&"process_mode", PROCESS_MODE_INHERIT if exists else PROCESS_MODE_DISABLED)
