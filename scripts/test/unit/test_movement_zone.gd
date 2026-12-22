# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [MovementZone] overrides movement profile only while player is inside, never shared resource itself.
extends GameIsolatedTest

const OVERRIDES: Dictionary[StringName, Variant] = { &"max_dashes": 7 }

var _player: PlayerBody
var _movement: Movement3DComponent
var _own_profile: MovementProfile


#region Setup/Teardown
# not in tree ∴ body wires ∅, zone only needs component below it
func before_each() -> void:
	super()
	_own_profile = MovementProfile.new()
	_movement = Movement3DComponent.new()
	_movement.profile = _own_profile
	_player = autofree(PlayerBody.new())
	_player.api = PlayerApi.new(null, null)
	_player.add_child(_movement)
#endregion


#region Tests
func test_overrides_only_count_inside() -> void:
	var zone: MovementZone = _add_movement_zone(OVERRIDES)
	zone.body_entered.emit(_player)
	assert_eq(_movement.profile.max_dashes, 7, "inside")
	zone.body_exited.emit(_player)
	assert_same(_movement.profile, _own_profile, "own profile back")


func test_shared_profile_stays_untouched() -> void:
	var max_dashes: int = _own_profile.max_dashes
	_add_movement_zone(OVERRIDES).body_entered.emit(_player)
	assert_eq(_own_profile.max_dashes, max_dashes)


func test_unknown_property_errors() -> void:
	_add_movement_zone({ &"max_dahses": 1 })
	assert_push_error("MovementProfile has no max_dahses")
#endregion


#region Helpers
func _add_movement_zone(overrides: Dictionary[StringName, Variant]) -> MovementZone:
	var zone: MovementZone = MovementZone.new()
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.overrides = overrides
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	return zone
#endregion
