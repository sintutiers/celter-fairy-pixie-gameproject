# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## NPC answer (FDD NPC: move or stand, how NPCs show opinion): parent [InteractableThing] shows
## [method PlayerApi.get_opinion] of [member npc] by what it does, never as number.
## >= [member likes_at]: follows player. <= [member dislikes_at]: keeps away + turns its back.
## Between: stands + watches. Stays within [member home_radius] of where it started.
## Opinion reread on [signal PlayerApi.fact_changed]. Parent must be [CharacterBody3D] ∴ walls stop it +
## gravity holds it on floor ([method CharacterBody3D.move_and_slide]).
## @experimental: Prototype for FDD questions, see questions rooms.
class_name OpinionBehavior
extends Node

## Opinion key, same as in dialogue [code]add_opinion("<npc>", 1)[/code].
@export var npc: String = ""
## Opinion it starts following at.
@export var likes_at: int = 1
## Opinion it starts avoiding at.
@export var dislikes_at: int = -1
## Follow stops this close, in metres.
@export var follow_distance: float = 2.5
## Keeps at least this far when avoiding, in metres.
@export var avoid_distance: float = 6.0
## Metres /second.
@export var speed: float = 2.0
## Max metres from start position.
@export var home_radius: float = 8.0

var _thing: InteractableThing
var _body: CharacterBody3D
var _player: Node3D
var _api: PlayerApi
var _home: Vector3
var _opinion: int = 0


func _ready() -> void:
	_thing = get_parent() as InteractableThing
	_body = get_parent() as CharacterBody3D
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _thing or not _body or not _player or npc == "":
		Log.error("%s: needs InteractableThing on CharacterBody3D parent, npc + 3D player in scene" % name)
		set_physics_process(false)
		return
	_home = _thing.global_position
	_opinion = _api.get_opinion(npc)
	_api.fact_changed.connect(_on_fact_changed)
	# stands still while talking
	_thing.started.connect(func(_by: PlayerApi) -> void: set_physics_process(false))
	_thing.finished.connect(func(_by: PlayerApi) -> void: set_physics_process(true))


func _physics_process(delta: float) -> void:
	var to_player: Vector3 = _player.global_position - _body.global_position
	to_player.y = 0.0
	var direction: Vector3 = Vector3.ZERO
	if _opinion >= likes_at and to_player.length() > follow_distance:
		direction = to_player.normalized()
	elif _opinion <= dislikes_at and to_player.length() < avoid_distance:
		direction = -to_player.normalized()
	if (_body.global_position + direction * speed * delta).distance_to(_home) > home_radius:
		direction = Vector3.ZERO
	_body.velocity.x = direction.x * speed
	_body.velocity.z = direction.z * speed
	if not _body.is_on_floor():
		_body.velocity += _body.get_gravity() * delta
	_body.move_and_slide()
	# look_at errors on own position
	if to_player.is_zero_approx():
		return
	# +z = face: watches player, unless it dislikes them
	var facing: Vector3 = -to_player if _opinion <= dislikes_at else to_player
	_body.look_at(_body.global_position + facing, Vector3.UP, true)


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key == PlayerApi.OPINION_FACT_PREFIX + npc:
		_opinion = _api.get_opinion(npc)
