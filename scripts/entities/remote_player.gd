# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Another player, shown from net_player row. Display only, no physics/input.
## Root of remote_player.tscn ([Node3D] w/ [AnimatedSprite3D] child) + remote_player_2d.tscn
## ([Node2D] w/ [AnimatedSprite2D] child, uses x + y of row, z ignored).
## Sprite animations must match [Animations]. Hidden while row is in other level.
class_name RemotePlayer
extends Node

## Seconds to ease toward latest position. Keep it above send interval of
## [NetSyncComponent], else motion stutters between updates.
@export var smoothing: float = 0.15

# 1 of both is set, by root type
var _root_3d: Node3D
var _root_2d: Node2D
# AnimatedSprite3D + 2D share no base class ∴ Node, accessed through AnimationComponent
var _sprite: Node
var _target_position: Vector3
var _is_placed: bool = false
# last animation reported missing, row repeats every update ∴ its logged once
var _missing_animation: String = ""


func _ready() -> void:
	var root: Node = self
	_root_3d = root as Node3D
	_root_2d = root as Node2D
	if not _root_3d and not _root_2d:
		Log.error("%s: root must be Node3D/Node2D" % name)
		set_process(false)
		return
	_sprite = Component.find_descendant_of_type(self, AnimatedSprite3D if _root_3d else AnimatedSprite2D)
	if not _sprite:
		Log.error("%s: no AnimatedSprite3D/2D child, position only" % name)


func _process(delta: float) -> void:
	_move_toward_target_position(1.0 - exp(-delta / smoothing))


## Applies latest row. First call snaps to position, not easing from origin.
func apply_net_player_row(row: FaerieNetPlayer) -> void:
	_target_position = Vector3(row.x, row.y, row.z)
	var is_in_level: bool = row.level == GameState.get_current_level_path()
	if _root_3d:
		_root_3d.visible = is_in_level
	elif _root_2d:
		_root_2d.visible = is_in_level
	if not _is_placed:
		_move_toward_target_position(1.0)
		_is_placed = true
	# already reported in _ready
	if not _sprite:
		return
	AnimationComponent.set_sprite_flip_h(_sprite, row.flip)
	if AnimationComponent.get_sprite_animation(_sprite) == row.animation:
		return
	var sprite_frames: SpriteFrames = AnimationComponent.get_sprite_frames(_sprite)
	if not sprite_frames or not sprite_frames.has_animation(row.animation):
		if row.animation != _missing_animation:
			_missing_animation = row.animation
			Log.error("%s: no animation '%s'" % [name, row.animation])
		return
	AnimationComponent.play_sprite_animation(_sprite, row.animation)


# weight 1 = snap
func _move_toward_target_position(weight: float) -> void:
	if _root_3d:
		_root_3d.global_position = _root_3d.global_position.lerp(_target_position, weight)
	elif _root_2d:
		var target_2d: Vector2 = Vector2(_target_position.x, _target_position.y)
		_root_2d.global_position = _root_2d.global_position.lerp(target_2d, weight)
