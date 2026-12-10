# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [HintZone] saves hint learned /label + only its own actions count as learning it.
## Learned is saved ∴ [GameIsolatedTest].
extends GameIsolatedTest


#region Tests
func test_learned_hint_is_saved_per_label() -> void:
	GameState.start_game()
	var zone: HintZone = _add_zone("jump", "big jump")
	assert_false(zone.is_done())
	zone.mark_done()
	assert_true(_add_zone("jump", "big jump").is_done(), "saved")
	assert_false(_add_zone("jump", "jump").is_done(), "other label, other hint")


func test_learning_emits_learned_without_game_state() -> void:
	var zone: HintZone = _add_zone("dash", "dash")
	watch_signals(zone)
	zone.mark_done()
	assert_signal_emitted_with_parameters(zone, "learned", [zone])


func test_only_own_actions_teach_hint() -> void:
	var zone: HintZone = _add_zone("crouch run", "sneak")
	var press: InputEventAction = InputEventAction.new()
	press.action = &"run"
	press.pressed = true
	assert_true(zone.is_hint_event(press))
	press.action = &"jump"
	assert_false(zone.is_hint_event(press))
#endregion


#region Helpers
func _add_zone(actions: String, label: String) -> HintZone:
	var zone: HintZone = HintZone.new()
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.actions = actions
	zone.label = label
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	return zone
#endregion
