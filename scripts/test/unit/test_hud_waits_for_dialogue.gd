# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [KeyHint] + [PickupToast] sit under balloon ∴ wait until dialogue ended.
extends GameIsolatedTest

const HINT_SCENE: PackedScene = preload("res://scenes/game/hud/key_hint.tscn")
const TOAST_SCENE: PackedScene = preload("res://scenes/game/hud/pickup_toast.tscn")


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
#endregion


#region Tests
func test_hint_hides_during_dialogue_and_learns_nothing() -> void:
	var zone: HintZone = HintZone.new()
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.actions = "jump"
	zone.label = "jump"
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	var hint: KeyHint = add_child_autofree(HINT_SCENE.instantiate()) as KeyHint
	var sender: GutInputSender = GutInputSender.new(Input)
	sender.set_auto_flush_input(true)
	zone.player_entered.emit(zone)
	assert_true(hint.visible)
	DialogueManager.dialogue_started.emit(null)
	sender.action_down(&"jump")
	sender.release_all()
	assert_false(hint.visible)
	assert_false(zone.is_done(), "key was for dialogue")
	DialogueManager.dialogue_ended.emit(null)
	assert_true(hint.visible, "back after dialogue")
	sender.action_down(&"jump")
	sender.release_all()
	assert_true(zone.is_done())


func test_toasts_of_dialogue_show_after_it() -> void:
	var player: PlayerBody = add_test_player()
	var toast: PickupToast = add_child_autofree(TOAST_SCENE.instantiate()) as PickupToast
	player.api.add_item("bread")
	DialogueManager.dialogue_started.emit(null)
	assert_eq(toast.modulate.a, 0.0, "balloon covers it")
	player.api.add_item("iron_nail")
	DialogueManager.dialogue_ended.emit(null)
	assert_eq(toast.modulate.a, 1.0)
	assert_string_contains(toast.text, "Bread")
	assert_eq(toast.text.count("\n"), 1, "both pickups")
#endregion
