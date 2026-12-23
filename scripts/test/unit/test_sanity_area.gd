# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [SanityArea] pauses drain only while player is inside + gives first entry bonus once, also after reload.
## Player is driven through body_entered + body_exited ∴ no physics overlap needed.
## Sanity is not in tree ∴ drain only runs when stepped w/ [method GutTest.simulate].
extends GameIsolatedTest

# uid:// key is used as is ∴ needs no real level scene
const LEVEL_PATH: String = "uid://test_level"
const START_SANITY: float = 50.0
const DRAIN_FRAMES: int = 5
const DELTA: float = 1.0 / 60.0

var _sanity: SanityComponent
var _body: PlayerBody


#region Setup/Teardown
# not in tree ∴ body wires ∅, only carries api
func before_each() -> void:
	super()
	_sanity = autofree(SanityComponent.new())
	_sanity.value = START_SANITY
	_body = autofree(PlayerBody.new())
	_body.api = PlayerApi.new(null, _sanity)
#endregion


#region Tests
func test_first_entry_bonus_is_given_once() -> void:
	var area: SanityArea = _add_area("")
	area.body_entered.emit(_body)
	area.body_exited.emit(_body)
	area.body_entered.emit(_body)
	assert_eq(_sanity.value, START_SANITY + area.profile.first_entry_sanity)


func test_bonus_stays_used_after_reload_with_persistent_id() -> void:
	GameState.start_game()
	GameState.set_current_level_path(LEVEL_PATH)
	var area: SanityArea = _add_area("test_spring")
	area.body_entered.emit(_body)
	area.body_exited.emit(_body)
	# like game restart
	GameState.unload()
	var reloaded: SanityArea = _add_area("test_spring")
	reloaded.body_entered.emit(_body)
	assert_eq(_sanity.value, START_SANITY + area.profile.first_entry_sanity)


func test_drain_is_paused_only_while_inside() -> void:
	_sanity.profile.drain_per_second = 60.0
	var area: SanityArea = _add_area("")
	# own profile ∵ base:sanity_area is shared w/ every other test
	area.profile = SanityAreaProfile.new()
	area.profile.first_entry_sanity = 0.0
	area.body_entered.emit(_body)
	var inside_value: float = _sanity.value
	simulate(_sanity, DRAIN_FRAMES, DELTA)
	assert_eq(_sanity.value, inside_value, "paused inside")
	area.body_exited.emit(_body)
	simulate(_sanity, DRAIN_FRAMES, DELTA)
	assert_lt(_sanity.value, inside_value, "drains again outside")


func test_sound_only_plays_inside() -> void:
	var profile: SanityAreaProfile = SanityAreaProfile.new()
	profile.sound = AudioStreamGenerator.new()
	profile.sound_fade_time = 0.05
	var area: SanityArea = _add_area("", profile)
	var player: AudioStreamPlayer = area.find_children("*", "AudioStreamPlayer", false, false)[0]
	assert_false(player.playing)
	area.body_entered.emit(_body)
	assert_true(player.playing)
	area.body_exited.emit(_body)
	await wait_seconds(0.2)
	assert_false(player.playing)


func test_area_without_shape_or_player_layer_errors() -> void:
	add_child_autofree(SanityArea.new())
	assert_push_error("no CollisionShape3D child")
	assert_push_error("misses player layer 2")
#endregion


#region Helpers
# shape + player layer ∴ area passes its own load check
func _add_area(persistent_id: String, profile: SanityAreaProfile = null) -> SanityArea:
	var area: SanityArea = SanityArea.new()
	area.collision_mask = PlayerZone.PLAYER_LAYER
	area.persistent_id = persistent_id
	area.profile = profile
	area.add_child(CollisionShape3D.new())
	add_child_autofree(area)
	return area
#endregion
