# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [InteractionComponent] tells once when thing in reach changes ∴ HUD never searches itself.
extends GameIsolatedTest

var _interaction: InteractionComponent
var _body: Node3D


#region Setup/Teardown
func before_each() -> void:
	super()
	_body = Node3D.new()
	_interaction = InteractionComponent.new()
	_interaction.body = _body
	_interaction.api = PlayerApi.new(null, null)
	_interaction.input_component = autofree(InputComponent.new())
	_body.add_child(_interaction)
	add_child_autofree(_body)
	watch_signals(_interaction)
#endregion


#region Tests
func test_nearest_thing_wins_and_is_told_once() -> void:
	_add_thing(1.5)
	var near: InteractableThing = _add_thing(0.5)
	await wait_physics_frames(6)
	assert_same(_interaction.nearest_interactable, near)
	assert_signal_emit_count(_interaction.nearest_interactable_changed, 1)


func test_locked_player_has_nothing_in_reach() -> void:
	_add_thing(0.5)
	await wait_physics_frames(6)
	_interaction.is_locked = true
	await wait_physics_frames(2)
	assert_null(_interaction.nearest_interactable)


func test_freed_thing_is_never_handed_out() -> void:
	var thing: InteractableThing = _add_thing(0.5)
	await wait_physics_frames(6)
	thing.free()
	assert_null(_interaction.nearest_interactable)
	await wait_physics_frames(2)
	assert_null(_interaction.nearest_interactable)
#endregion


#region Helpers
func _add_thing(distance: float) -> InteractableThing:
	var thing: InteractableThing = InteractableThing.new()
	thing.position = Vector3(distance, 0, 0)
	add_child_autofree(thing)
	return thing
#endregion
