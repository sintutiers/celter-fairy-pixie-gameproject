# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## NPC answer (FDD NPC: move or stand, how NPCs show opinion): parent [InteractableThing] shows
## [method PlayerApi.get_opinion] of [member npc] by what it does, never as number.
## >= [member likes_at]: follows player. <= [member dislikes_at]: keeps away + turns its back.
## Between: stands + watches. Stays within [member home_radius] of where it started.
## Opinion read on ready + after each talk ∵ only dialogue changes it + facts have ∅ signal.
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
var _player: Node3D
var _api: PlayerApi
var _home: Vector3
var _opinion: int = 0


func _ready() -> void:
	_thing = get_parent() as InteractableThing
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _thing or not _player or npc == "":
		Log.error("%s: needs InteractableThing parent, npc + 3D player in scene" % name)
		set_physics_process(false)
		return
	_home = _thing.global_position
	_opinion = _api.get_opinion(npc)
	# stands still while talking
	_thing.started.connect(func(_by: PlayerApi) -> void: set_physics_process(false))
	_thing.finished.connect(_on_talk_finished)


func _physics_process(delta: float) -> void:
	var to_player: Vector3 = _player.global_position - _thing.global_position
	to_player.y = 0.0
	if to_player.is_zero_approx():
		return
	var step: Vector3 = Vector3.ZERO
	if _opinion >= likes_at and to_player.length() > follow_distance:
		step = to_player.normalized() * speed * delta
	elif _opinion <= dislikes_at and to_player.length() < avoid_distance:
		step = -to_player.normalized() * speed * delta
	var target: Vector3 = _thing.global_position + step
	if target.distance_to(_home) <= home_radius:
		_thing.global_position = target
	# +z = face: watches player, unless it dislikes them
	var facing: Vector3 = -to_player if _opinion <= dislikes_at else to_player
	_thing.look_at(_thing.global_position + facing, Vector3.UP, true)


func _on_talk_finished(_by: PlayerApi) -> void:
	_opinion = _api.get_opinion(npc)
	set_physics_process(true)
