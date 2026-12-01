# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Spawns player where this marker stands ∴ level holds one spawner
## instead of its own copy of player scene.
## Player becomes child of spawner + is found like any other player,
## through [method PlayerApi.find_local_player_api].
## Per level changes + editor preview: instance player scene as child of spawner w/
## Load As Placeholder, see [PlaceholderResolver].
class_name PlayerSpawner
extends Marker3D

## Spawned as player when spawner has no player child, root must be [Node3D].
@export var player_scene: PackedScene = preload("res://scenes/game/player.tscn")
## Gets player as follow target. Leave ∅ for level w/ fixed camera.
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
		_player = _spawn_player_scene()
	if _player and camera:
		camera.follow_target = _player


func _spawn_player_scene() -> Node3D:
	if not player_scene:
		Log.error("%s: no player_scene, level has no player" % name)
		return null
	var player: Node3D = player_scene.instantiate() as Node3D
	if not player:
		Log.error("%s: player_scene root is not a Node3D, level has no player" % name)
		return null
	add_child(player)
	return player
