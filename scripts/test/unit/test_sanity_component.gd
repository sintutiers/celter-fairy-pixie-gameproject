# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [SanityComponent] meter: clamping, zones, depleted, hits + drain w/ nested pauses + wrong use errors.
## Bare components, not in tree (except load test) ∴ ∅ saved value/drain option is read.
## Drain is stepped w/ [method GutTest.simulate], not real physics frames.
## Sanity reads + writes save ∴ [GameIsolatedTest].
extends GameIsolatedTest

const MAX_SANITY: float = 100.0
const THRESHOLDS: Array[float] = [0.25, 0.5, 0.75]
const DRAIN_PER_SECOND: float = 60.0
const DRAIN_FRAMES: int = 5
const DELTA: float = 1.0 / 60.0


#region Meter
func test_value_is_clamped_to_meter() -> void:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	sanity.set_current_sanity_value(150.0)
	assert_eq(sanity.value, sanity.max_sanity)
	sanity.add_sanity(-500.0)
	assert_eq(sanity.value, 0.0)


func test_zone_follows_thresholds() -> void:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	sanity.profile.max_sanity = MAX_SANITY
	sanity.profile.thresholds = PackedFloat32Array(THRESHOLDS)
	watch_signals(sanity)
	sanity.set_current_sanity_value(80.0)
	assert_eq(sanity.zone, 3)
	sanity.set_current_sanity_value(30.0)
	assert_eq(sanity.zone, 1)
	sanity.set_current_sanity_value(10.0)
	assert_eq(sanity.zone, 0)
	assert_signal_emit_count(sanity.zone_changed, 3)


func test_depleted_fires_once_at_zero() -> void:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	sanity.set_current_sanity_value(10.0)
	watch_signals(sanity)
	sanity.add_sanity(-20.0)
	sanity.add_sanity(-5.0)
	assert_signal_emit_count(sanity.depleted, 1)


func test_values_per_zone_must_match_zone_count() -> void:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	assert_true(sanity.has_one_value_per_zone(sanity.get_zone_count(), sanity, "values"))
	assert_false(sanity.has_one_value_per_zone(sanity.get_zone_count() - 1, sanity, "values"))
	assert_push_error("values needs")


func test_damaged_only_on_hits() -> void:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	sanity.set_current_sanity_value(50.0)
	watch_signals(sanity)
	sanity.add_sanity(-5.0)
	assert_signal_not_emitted(sanity, "damaged", "drain/dialogue cost")
	sanity.take_sanity_damage(8.0)
	assert_signal_emitted_with_parameters(sanity, "damaged", [8.0])
	assert_eq(sanity.value, 37.0)


func test_starts_full_without_save() -> void:
	var sanity: SanityComponent = SanityComponent.new()
	add_child_autofree(sanity)
	assert_eq(sanity.value, sanity.max_sanity)
#endregion


#region Drain
func test_drain_lowers_value_by_drain_per_second() -> void:
	var sanity: SanityComponent = _make_draining_sanity()
	simulate(sanity, DRAIN_FRAMES, DELTA)
	assert_almost_eq(sanity.value, MAX_SANITY - DRAIN_PER_SECOND * DELTA * DRAIN_FRAMES, 0.001)


func test_nested_pauses_need_every_resume() -> void:
	var sanity: SanityComponent = _make_draining_sanity()
	sanity.pause_sanity_drain()
	sanity.pause_sanity_drain()
	sanity.resume_sanity_drain()
	simulate(sanity, DRAIN_FRAMES, DELTA)
	assert_eq(sanity.value, MAX_SANITY, "1 pause still open")
	sanity.resume_sanity_drain()
	simulate(sanity, DRAIN_FRAMES, DELTA)
	assert_lt(sanity.value, MAX_SANITY)
#endregion


#region Fail loudly
func test_resume_without_pause_errors() -> void:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	sanity.resume_sanity_drain()
	assert_push_error("without matching pause_sanity_drain")


func test_thresholds_out_of_order_error() -> void:
	var sanity: SanityComponent = SanityComponent.new()
	sanity.profile.thresholds = PackedFloat32Array([0.5, 0.25])
	add_child_autofree(sanity)
	# check is in _on_setup, which is deferred, 1 frame can be flaky (GUT Awaiting docs)
	await wait_process_frames(2)
	assert_push_error("thresholds must be ascending")


func test_zero_max_sanity_errors() -> void:
	var sanity: SanityComponent = SanityComponent.new()
	sanity.profile.max_sanity = 0.0
	add_child_autofree(sanity)
	assert_push_error("max_sanity must be above 0")
#endregion


#region Helpers
# starts full, value is only set in _on_ready otherwise
func _make_draining_sanity() -> SanityComponent:
	var sanity: SanityComponent = autofree(SanityComponent.new())
	sanity.profile.max_sanity = MAX_SANITY
	sanity.set_current_sanity_value(MAX_SANITY)
	sanity.profile.drain_per_second = DRAIN_PER_SECOND
	return sanity
#endregion
