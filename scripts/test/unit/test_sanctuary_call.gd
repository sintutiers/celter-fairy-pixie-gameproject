# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [SanctuaryCall] glows from walk in until player reaches sanctuary, then stays off.
extends GameIsolatedTest

var _player: PlayerBody
var _call: SanctuaryCall


#region Setup/Teardown
func before_each() -> void:
	super()
	_player = add_test_player()
	_add_call()
#endregion


#region Tests
func test_glows_until_player_is_in_sanctuary() -> void:
	assert_eq(_call.light.light_energy, 0.0, "dark at start")
	_call.body_entered.emit(_player)
	await wait_seconds(0.1)
	assert_gt(_call.light.light_energy, 0.0, "calls")
	_call.body_exited.emit(_player)
	await wait_seconds(0.1)
	assert_gt(_call.light.light_energy, 0.0, "still calls outside of loud area")
	_call.sanctuary.body_entered.emit(_player)
	await wait_seconds(0.2)
	assert_almost_eq(_call.light.light_energy, 0.0, 0.001, "reached")


func test_loud_area_is_off_once_sanctuary_is_reached() -> void:
	assert_true(_call.monitoring)
	assert_true(_call.ground.visible)
	_call.sanctuary.body_entered.emit(_player)
	await wait_process_frames(2)
	assert_false(_call.monitoring)
	assert_false(_call.ground.visible)


func test_disc_material_of_scene_is_not_touched() -> void:
	assert_false((_call.get_meta(&"scene_material") as StandardMaterial3D).emission_enabled)
	assert_true((_call.disc.material as StandardMaterial3D).emission_enabled)
#endregion


#region Helpers
func _add_call() -> void:
	_call = _set_up_area(SanctuaryCall.new()) as SanctuaryCall
	_call.sanctuary = _set_up_area(SanityArea.new())
	add_child_autofree(_call.sanctuary)
	_call.disc = autofree(CSGCylinder3D.new())
	_call.disc.material = StandardMaterial3D.new()
	_call.set_meta(&"scene_material", _call.disc.material)
	_call.light = autofree(OmniLight3D.new())
	_call.ground = autofree(Node3D.new())
	_call.pulse_seconds = 0.05
	_call.fade_seconds = 0.05
	add_child_autofree(_call)


# shape + player layer ∴ area passes its own load check
func _set_up_area(area: SanityArea) -> SanityArea:
	area.collision_mask = PlayerZone.PLAYER_LAYER
	area.profile = SanityAreaProfile.new()
	area.add_child(CollisionShape3D.new())
	return area
#endregion
