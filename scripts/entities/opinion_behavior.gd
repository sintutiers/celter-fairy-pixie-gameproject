# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## NPC answer (FDD NPC: move or stand, how NPCs show opinion): parent [InteractableThing] shows
## [method PlayerApi.get_opinion] of npc by what it does, never as number.
## >= likes_at: follows player. <= dislikes_at: keeps away + turns its back.
## Between: stands + watches. Stays within home_radius of where it started.
## Opinion reread on [signal GameStateEvents.fact_changed]. Parent must be [CharacterBody3D] ∴ walls stop it +
## gravity holds it on floor ([method CharacterBody3D.move_and_slide]).
## @experimental: Prototype for FDD questions, see showcase 19_Npc.
class_name OpinionBehavior
extends ThingBehavior

## Opinion key, same as in dialogue [code]add_opinion("<npc>", 1)[/code].
@export var npc: String = ""
const DEFAULT_PROFILE_ID: String = "base:opinion"
## Numbers, shared by everything w/ same profile. ∅ = DEFAULT_PROFILE_ID.
@export var profile: OpinionProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile

var _thing: InteractableThing
var _body: CharacterBody3D
var _home: Vector3
var _opinion: int = 0


func _on_behavior_ready() -> void:
	_thing = _parent as InteractableThing
	_body = _parent as CharacterBody3D
	if not _thing or not _body or npc == "":
		Log.error("%s: needs InteractableThing on CharacterBody3D parent + npc" % name)
		set_physics_process(false)
		return
	_home = _thing.global_position
	_opinion = _api.get_opinion(npc)
	GameState.events.fact_changed.connect(_on_fact_changed)
	# stands still while talking
	_thing.started.connect(func(_by: PlayerApi) -> void: set_physics_process(false))
	_thing.finished.connect(func(_by: PlayerApi) -> void: set_physics_process(true))


func _physics_process(delta: float) -> void:
	var to_player: Vector3 = _player.global_position - _body.global_position
	to_player.y = 0.0
	var direction: Vector3 = Vector3.ZERO
	if _opinion >= profile.likes_at and to_player.length() > profile.follow_distance:
		direction = to_player.normalized()
	elif _opinion <= profile.dislikes_at and to_player.length() < profile.avoid_distance:
		direction = -to_player.normalized()
	if (_body.global_position + direction * profile.speed * delta).distance_to(_home) > profile.home_radius:
		direction = Vector3.ZERO
	_body.velocity.x = direction.x * profile.speed
	_body.velocity.z = direction.z * profile.speed
	if not _body.is_on_floor():
		_body.velocity += _body.get_gravity() * delta
	_body.move_and_slide()
	face_horizontally(_body, _player.global_position, _opinion <= profile.dislikes_at)


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key == SaveKeys.OPINION_FACT_PREFIX + npc:
		_opinion = _api.get_opinion(npc)
