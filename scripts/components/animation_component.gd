# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Picks sprite animation from [PlatformerMovementBase] signals.
## Dependencies (sprite, movement_component) are injected by body, all required.
## Sprite can be [AnimatedSprite3D]/[AnimatedSprite2D].
class_name AnimationComponent
extends Component

@export_group("Flip")
## Seconds for full turn squash.
@export var flip_duration: float = 0.1

## [AnimatedSprite3D]/[AnimatedSprite2D]. Typed [Node] ∵ they share no base class.
var sprite: Node
var movement_component: PlatformerMovementBase

var _is_airborne: bool = false
# ground motion changes wait until landing animation ends
var _is_landing: bool = false
# tumbling (airspin) must not be replaced by falling loop
var _is_tumbling: bool = false
var _pending_ground_motion: StringName = Animations.IDLE
var _flip_tween: Tween
var _base_scale_x: float = 1.0


func _on_setup() -> void:
	var dependencies: Dictionary = { "sprite": sprite, "movement_component": movement_component }
	if not _require_dependencies(dependencies):
		return
	_check_sprite_animations()
	_base_scale_x = get_sprite_scale_x(sprite)
	sprite.connect(&"animation_finished", _on_sprite_animation_finished)
	movement_component.ground_motion_changed.connect(_on_ground_motion_changed)
	movement_component.jumped.connect(_on_jumped)
	movement_component.wall_jumped.connect(_on_wall_jumped)
	movement_component.landed.connect(_on_landed)
	movement_component.wall_slid.connect(_on_wall_slid)
	movement_component.fell_from_wall.connect(_on_fell_from_wall)
	movement_component.dashed.connect(_on_dashed)
	movement_component.started_falling.connect(_on_started_falling)
	movement_component.flipped.connect(_on_facing_flipped)
	set_sprite_flip_h(sprite, not movement_component.default_facing_right)


# missing animation only shows once that move happens (wall slide) ∴ all checked on load
func _check_sprite_animations() -> void:
	var sprite_frames: SpriteFrames = get_sprite_frames(sprite)
	if not sprite_frames:
		Log.error("%s: sprite has no SpriteFrames, nothing animates" % name)
		return
	var animations_script: Script = Animations
	for animation: StringName in animations_script.get_script_constant_map().values():
		if not sprite_frames.has_animation(animation):
			Log.error("%s: sprite has no animation \"%s\" from Animations" % [name, animation])


func _play_airborne_animation(animation: StringName, tumbling: bool = false) -> void:
	_is_airborne = true
	_is_tumbling = tumbling
	play_sprite_animation(sprite, animation)


func _on_ground_motion_changed(motion: StringName) -> void:
	if _is_landing:
		# moving cuts landing short, anything else waits for it
		if motion == Animations.WALK or motion == Animations.RUN:
			_is_landing = false
			play_sprite_animation(sprite, motion)
			return
		_pending_ground_motion = motion
		return
	if _is_airborne:
		return
	play_sprite_animation(sprite, motion)


func _on_jumped(jump_count: int) -> void:
	_play_airborne_animation(Animations.JUMP if jump_count == 1 else Animations.AIRSPIN, jump_count != 1)


func _on_wall_jumped() -> void:
	_play_airborne_animation(Animations.JUMP)


func _on_fell_from_wall() -> void:
	_play_airborne_animation(Animations.AIRSPIN, true)


func _on_wall_slid() -> void:
	_play_airborne_animation(Animations.WALL_SLIDE)


func _on_dashed() -> void:
	_play_airborne_animation(Animations.DASH)


func _on_landed(motion: StringName) -> void:
	_is_airborne = false
	_is_tumbling = false
	_pending_ground_motion = motion
	# already moving on touchdown: motion wont change during landing to cut it short ∴ skip it
	if motion == Animations.WALK or motion == Animations.RUN:
		_is_landing = false
		play_sprite_animation(sprite, motion)
		return
	_is_landing = true
	play_sprite_animation(sprite, Animations.LAND)


func _on_started_falling() -> void:
	if _is_tumbling:
		return
	_is_airborne = true
	play_sprite_animation(sprite, Animations.FALLING)


func _on_sprite_animation_finished() -> void:
	if get_sprite_animation(sprite) != Animations.LAND:
		return
	_is_landing = false
	play_sprite_animation(sprite, _pending_ground_motion)


func _on_facing_flipped(new_facing_x: float) -> void:
	var is_facing_left: bool = new_facing_x < 0.0
	if _flip_tween:
		_flip_tween.kill()
	_flip_tween = create_tween()
	_flip_tween.tween_property(sprite, "scale:x", 0.0, flip_duration * 0.5)
	_flip_tween.tween_callback(func() -> void: set_sprite_flip_h(sprite, is_facing_left))
	_flip_tween.tween_property(sprite, "scale:x", _base_scale_x, flip_duration * 0.5)


#region Sprite access
# AnimatedSprite2D + 3D share no base class ∴ sprite is Node. These are only unsafe access
# to it in project, both types have these members. RemotePlayer + NetSyncComponent use them too

## Plays animation on [AnimatedSprite3D]/[AnimatedSprite2D] sprite.
static func play_sprite_animation(sprite: Node, animation: StringName) -> void:
	sprite.play(animation)


static func get_sprite_animation(sprite: Node) -> StringName:
	return sprite.animation


static func set_sprite_flip_h(sprite: Node, flipped: bool) -> void:
	sprite.flip_h = flipped


static func is_sprite_flip_h(sprite: Node) -> bool:
	return sprite.flip_h


## Null when sprite has ∅.
static func get_sprite_frames(sprite: Node) -> SpriteFrames:
	return sprite.sprite_frames


static func get_sprite_scale_x(sprite: Node) -> float:
	return sprite.scale.x
#endregion
