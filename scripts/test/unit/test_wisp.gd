# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [Wisp] hits, fakes + items that change it.
extends GameIsolatedTest

const WISP_ID: String = "core_wisp:wisp"
const IRON_ID: String = "iron_nail"
const MIRROR_ID: String = "cracked_mirror"

var _player: PlayerBody


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_player = add_test_player()
	_player.global_position = Vector3(1, 0, 0)
#endregion


#region Tests
func test_real_wisp_dies_after_its_hits() -> void:
	var wisp: Wisp = _add_wisp(false)
	for _swing: int in wisp.profile.hits - 1:
		wisp.finished.emit(_player.api)
	assert_false(wisp.is_queued_for_deletion(), "1 hit left")
	wisp.finished.emit(_player.api)
	assert_true(wisp.is_queued_for_deletion())


func test_iron_kills_in_one_swing() -> void:
	var wisp: Wisp = _add_wisp(false)
	_player.api.add_item(IRON_ID)
	wisp.finished.emit(_player.api)
	assert_true(wisp.is_queued_for_deletion())


func test_touch_costs_sanity_and_knocks_wisp_back() -> void:
	var wisp: Wisp = _add_wisp(false)
	wisp.touch_area.body_entered.emit(_player)
	assert_eq(_player.api.sanity.value, _player.api.sanity.max_sanity - wisp.profile.touch_sanity)
	assert_almost_eq(wisp.global_position.x, -wisp.profile.knockback, 0.001, "away from player")


func test_fake_does_no_damage_and_vanishes_on_touch() -> void:
	var wisp: Wisp = _add_wisp(true)
	wisp.touch_area.body_entered.emit(_player)
	assert_eq(_player.api.sanity.value, _player.api.sanity.max_sanity)
	assert_true(wisp.is_queued_for_deletion())


func test_mirror_takes_eyes_of_fakes_only() -> void:
	var fake: Wisp = _add_wisp(true)
	var real: Wisp = _add_wisp(false)
	_player.api.add_item(MIRROR_ID)
	assert_false(fake.eyes.visible, "fake")
	assert_true(real.eyes.visible, "real")
#endregion


#region Helpers
func _add_wisp(is_fake: bool) -> Wisp:
	var wisp: Wisp = ModLoader.instantiate_scene(WISP_ID) as Wisp
	wisp.is_fake = is_fake
	add_child_autofree(wisp)
	return wisp
#endregion
