# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [OpinionBehavior] walks npc to/away from player by opinion, never past home_radius.
extends GameIsolatedTest

const NPC: String = "cassie"
const DELTA: float = 1.0 / 60.0
const PLAYER_DISTANCE: float = 4.0

var _player: PlayerBody
var _thing: InteractableThing
var _behavior: OpinionBehavior


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_player = add_test_player()
	_player.global_position = Vector3(PLAYER_DISTANCE, 0, 0)
#endregion


#region Tests
func test_npc_that_likes_player_follows() -> void:
	_add_npc()
	_player.api.add_opinion(NPC, _behavior.profile.likes_at)
	assert_gt(_get_walk_speed_toward_player(), 0.0)


func test_npc_that_dislikes_player_keeps_away() -> void:
	_add_npc()
	_player.api.add_opinion(NPC, _behavior.profile.dislikes_at)
	assert_lt(_get_walk_speed_toward_player(), 0.0)


func test_neutral_npc_stands() -> void:
	_add_npc()
	assert_eq(_get_walk_speed_toward_player(), 0.0)


func test_npc_never_leaves_home_radius() -> void:
	_add_npc()
	_behavior.profile.home_radius = 0.0
	_player.api.add_opinion(NPC, _behavior.profile.likes_at)
	assert_eq(_get_walk_speed_toward_player(), 0.0)


func test_npc_stands_still_while_talking() -> void:
	_add_npc()
	_thing.started.emit(_player.api)
	assert_false(_behavior.is_physics_processing(), "talking")
	_thing.finished.emit(_player.api)
	assert_true(_behavior.is_physics_processing(), "done")
#endregion


#region Helpers
# script on body ∴ thing is both InteractableThing + CharacterBody3D, same as npc scenes
func _add_npc() -> void:
	var body: Node = CharacterBody3D.new()
	body.set_script(InteractableThing)
	_thing = body as InteractableThing
	_behavior = OpinionBehavior.new()
	_behavior.npc = NPC
	_behavior.profile = OpinionProfile.new()
	body.add_child(_behavior)
	add_child_autofree(body)


# player stands on +x
func _get_walk_speed_toward_player() -> float:
	simulate(_behavior, 1, DELTA)
	var body: Node = _thing
	return (body as CharacterBody3D).velocity.x
#endregion
