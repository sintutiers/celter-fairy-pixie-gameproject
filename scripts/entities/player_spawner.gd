# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Where player starts: player.tscn (base:player) instanced as child w/ Load As Placeholder ∴
## [PlaceholderResolver] spawns it through mods (swapped player/scripts/values) + editor shows it.
## Hands player to player camera as follow target. Player is found like any other player,
## through [method PlayerApi.find_local_player_api].
class_name PlayerSpawner
extends Marker3D

## Group of player camera in [code]level_rig.tscn[/code], used when camera is ∅. Only one in own level.
const PLAYER_CAMERA_GROUP: StringName = &"player_camera"

## Gets player as follow target. ∅ = camera in PLAYER_CAMERA_GROUP (level rig)/fixed camera when ∅ is in it.
@export var camera: PhantomCamera3D

var _player: Node3D


# not in _ready: every _enter_tree in level runs before first _ready ∴ player +
# its api exist for any _ready that looks them up (level script, HUD), whatever node order
func _enter_tree() -> void:
	# runs again when spawner is moved in tree
	if _player:
		return
	# level root resolves first, this covers scenes w/o level.gd (test zoos)
	PlaceholderResolver.resolve_placeholders(self)
	for child: Node in get_children():
		if child is Node3D:
			_player = child
			break
	if not _player:
		Log.error("%s: needs player.tscn as child (Load As Placeholder), level has no player" % name)
		return
	if not camera:
		# own level only ∴ 2 levels/rigs at once dont mix
		for node: Node in get_tree().get_nodes_in_group(PLAYER_CAMERA_GROUP):
			if node is PhantomCamera3D and (not owner or owner.is_ancestor_of(node)):
				camera = node as PhantomCamera3D
				break
	if camera:
		camera.follow_target = _player
