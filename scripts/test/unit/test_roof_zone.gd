# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [RoofZone] turns roofs into dither while player is inside + leaves them solid outside.
extends GameIsolatedTest

var _player: PlayerBody
var _roof: CSGBox3D


#region Setup/Teardown
func before_each() -> void:
	super()
	_player = add_test_player()
#endregion


#region Tests
func test_roof_is_see_through_only_while_inside() -> void:
	var zone: RoofZone = _add_roof_zone(StandardMaterial3D.new())
	zone.body_entered.emit(_player)
	assert_eq(_get_roof_parameter(&"roof_fade"), 1.0, "inside")
	zone.body_exited.emit(_player)
	assert_eq(_get_roof_parameter(&"roof_fade"), 0.0, "outside")
	assert_false(zone.is_processing(), "sleeps once roof is solid")


func test_hole_follows_player() -> void:
	var zone: RoofZone = _add_roof_zone(StandardMaterial3D.new())
	zone.body_entered.emit(_player)
	_player.global_position = Vector3(3, 1, -2)
	simulate(zone, 1, 0.1)
	assert_eq(_get_roof_parameter(&"player_position"), Vector3(3, 1, -2))


# camera spring arm masks layer 1 ∴ roof on it pulls camera in
func test_roof_leaves_camera_layer() -> void:
	_add_roof_zone(StandardMaterial3D.new())
	assert_eq(_roof.collision_layer, RoofZone.ROOF_LAYER)


func test_roof_without_standard_material_errors() -> void:
	_add_roof_zone(null)
	assert_push_error("needs StandardMaterial3D")
#endregion


#region Helpers
func _add_roof_zone(material: Material) -> RoofZone:
	_roof = CSGBox3D.new()
	_roof.material = material
	add_child_autofree(_roof)
	var zone: RoofZone = RoofZone.new()
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.roofs = [_roof]
	zone.fade_seconds = 0.0
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	return zone


func _get_roof_parameter(parameter: StringName) -> Variant:
	return (_roof.material_override as ShaderMaterial).get_shader_parameter(parameter)
#endregion
