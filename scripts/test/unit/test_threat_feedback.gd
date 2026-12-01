# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ThreatFeedbackProfile] nearness + damage math.
extends GutTest

var _profile: ThreatFeedbackProfile


#region Setup/Teardown
func before_each() -> void:
	_profile = ThreatFeedbackProfile.new()
#endregion


#region Tests
func test_nearness_is_zero_far_away_and_full_up_close() -> void:
	assert_eq(_profile.get_nearness(_profile.near_distance + 1.0), 0.0)
	assert_eq(_profile.get_nearness(_profile.full_distance - 0.5), 1.0)
	var halfway: float = (_profile.near_distance + _profile.full_distance) / 2.0
	assert_almost_eq(_profile.get_nearness(halfway), 0.5, 0.001)


func test_no_enemy_means_no_nearness() -> void:
	assert_eq(_profile.get_nearness(INF), 0.0)


func test_damage_strength_scales_up_to_full_damage() -> void:
	assert_almost_eq(_profile.get_damage_strength(_profile.full_damage / 2.0), 0.5, 0.001)
	assert_eq(_profile.get_damage_strength(_profile.full_damage * 3.0), 1.0)
#endregion
