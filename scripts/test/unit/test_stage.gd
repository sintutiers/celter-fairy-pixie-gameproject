# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [Stage] directions dialogue uses, + [LoopZone]/[LinkedDoor] that move player through it. Camera needs host ∴ not in here.
extends GameIsolatedTest

var _player: PlayerBody
var _stage: Stage


#region Setup/Teardown
func before_each() -> void:
	super()
	_player = add_test_player()
	_stage = _player.api.stage
#endregion


#region Stage
func test_player_lands_w_feet_on_spot() -> void:
	_add_spot("Spot", Vector3(3, 0.5, -2))
	_player.velocity = Vector3.ONE
	_stage.move_player("Spot")
	assert_eq(_player.global_position, Vector3(3, 1.5, -2))
	assert_eq(_player.velocity, Vector3.ZERO)


func test_thing_slides_to_spot() -> void:
	var thing: Node3D = _add_spot("Thing", Vector3.ZERO)
	_add_spot("Spot", Vector3(0, 0, 5))
	await _stage.move_thing("Thing", "Spot", 0.05)
	assert_almost_eq(thing.global_position, Vector3(0, 0, 5), Vector3.ONE * 0.001)


func test_typo_errors_and_moves_nothing() -> void:
	_stage.move_player("Spto")
	assert_push_error("0 nodes named \"Spto\"")
	assert_eq(_player.global_position, Vector3.ZERO)


func test_dialogue_that_forgets_fade_in_doesnt_stay_black() -> void:
	await _stage.fade_out(0.0)
	var fade: ColorRect = get_node("StageFade").get_child(0) as ColorRect
	autofree(fade.get_parent())
	assert_almost_eq(fade.modulate.a, 1.0, 0.01)
	DialogueManager.dialogue_ended.emit(null)
	await wait_seconds(0.7)
	assert_almost_eq(fade.modulate.a, 0.0, 0.01)


func test_title_is_gone_after_its_time() -> void:
	_stage.show_title("Name", 0.1)
	var layer: Node = get_node("StageFade")
	autofree(layer)
	assert_eq(layer.get_child_count(), 2, "fade + title")
	await wait_seconds(2.0 * Stage.TITLE_FADE_SECONDS + 0.5)
	assert_eq(layer.get_child_count(), 1, "only fade")


func test_hidden_hud_is_back_after_dialogue() -> void:
	var hud: CanvasLayer = CanvasLayer.new()
	hud.name = "HUD"
	add_child_autofree(hud)
	_stage.hide_hud()
	assert_false(hud.visible)
	DialogueManager.dialogue_ended.emit(null)
	assert_true(hud.visible)
#endregion


#region Loop zone
func test_loop_keeps_place_and_speed() -> void:
	var zone: LoopZone = _add_loop_zone()
	_player.global_position = Vector3(1, 0, -9)
	_player.velocity = Vector3.FORWARD
	zone.body_entered.emit(_player)
	assert_eq(_player.global_position, Vector3(1, 0, -1))
	assert_eq(_player.velocity, Vector3.FORWARD)


func test_loop_lets_sane_player_through() -> void:
	var zone: LoopZone = _add_loop_zone()
	zone.min_sanity_stage = 3
	_player.global_position = Vector3(0, 0, -9)
	zone.body_entered.emit(_player)
	assert_eq(_player.global_position, Vector3(0, 0, -9), "full sanity")
	_player.api.sanity.value = 1.0
	zone.body_entered.emit(_player)
	assert_eq(_player.global_position, Vector3(0, 0, -1), "lowest sanity")
#endregion


#region Linked door
func test_door_leads_elsewhere_at_low_sanity() -> void:
	var door: LinkedDoor = LinkedDoor.new()
	door.target = _add_spot("There", Vector3(5, 0, 0))
	door.low_sanity_target = _add_spot("Elsewhere", Vector3(-5, 0, 0))
	door.fade_seconds = 0.0
	add_child_autofree(door)
	await door.execute_interaction_for_actor(_player.api)
	await wait_seconds(0.2)
	autofree(get_node("StageFade"))
	assert_eq(_player.global_position, Vector3(5, 1, 0), "full sanity")
	_player.api.sanity.value = 1.0
	await door.execute_interaction_for_actor(_player.api)
	await wait_seconds(0.2)
	assert_eq(_player.global_position, Vector3(-5, 1, 0), "lowest sanity")
#endregion


#region Helpers
func _add_spot(spot_name: String, spot_position: Vector3) -> Node3D:
	var spot: Marker3D = Marker3D.new()
	spot.name = spot_name
	add_child_autofree(spot)
	spot.global_position = spot_position
	return spot


func _add_loop_zone() -> LoopZone:
	var zone: LoopZone = LoopZone.new()
	zone.position = Vector3(0, 0, -8)
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.target = _add_spot("LoopTarget", Vector3.ZERO)
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	return zone
#endregion
