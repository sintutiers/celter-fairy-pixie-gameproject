# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [Presence] parent only exists in its sanity zones/w/ bad standing.
extends GameIsolatedTest

const NPC: String = "fairy"

var _player: PlayerBody
var _parent: Node3D


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_player = add_test_player()
#endregion


#region Tests
func test_parent_exists_only_in_its_zones() -> void:
	var profile: PresenceProfile = PresenceProfile.new()
	profile.max_zone = 0
	_add_presence(profile)
	assert_false(_parent.visible, "full sanity")
	_player.api.sanity.value = 1.0
	assert_true(_parent.visible, "lowest zone")
	_player.api.sanity.value = _player.api.sanity.max_sanity
	assert_false(_parent.visible, "full again")


# invisible wall would still block player
func test_absent_parent_is_disabled() -> void:
	var profile: PresenceProfile = PresenceProfile.new()
	profile.max_zone = 0
	_add_presence(profile)
	await wait_process_frames(2)
	assert_eq(_parent.process_mode, Node.PROCESS_MODE_DISABLED)


func test_bad_standing_is_reread_on_fact() -> void:
	var profile: PresenceProfile = PresenceProfile.new()
	profile.max_zone = _player.api.sanity.get_zone_count()
	profile.needs_bad_standing = true
	_add_presence(profile)
	assert_false(_parent.visible, "good standing")
	_player.api.add_opinion(NPC, profile.dick_at)
	assert_true(_parent.visible, "bad standing")


func test_debt_to_anyone_counts_for_bad_standing() -> void:
	var profile: PresenceProfile = PresenceProfile.new()
	profile.max_zone = _player.api.sanity.get_zone_count()
	profile.needs_bad_standing = true
	_add_presence(profile)
	_player.api.add_debt_to("teto", profile.bankrupt_at)
	assert_true(_parent.visible, "bankrupt")
#endregion


#region Helpers
func _add_presence(profile: PresenceProfile) -> void:
	_parent = Node3D.new()
	var presence: Presence = Presence.new()
	presence.profile = profile
	_parent.add_child(presence)
	add_child_autofree(_parent)
#endregion
