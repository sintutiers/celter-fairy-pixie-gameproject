# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [method DebugCommands.get_collision_purpose] picks color group by area shape belongs to.
## Areas stay out of tree ∴ their load checks dont run.
extends GutTest


#region Tests
func test_explanation_zone_shape() -> void:
	assert_eq(DebugCommands.get_collision_purpose(_add_shape_to(ExplanationZone.new())), &"explanation")


func test_sanctuary_vs_drain_area() -> void:
	assert_eq(DebugCommands.get_collision_purpose(_add_shape_to(SanityArea.new())), &"sanctuary")
	var drain: SanityArea = SanityArea.new()
	drain.profile = SanityAreaProfile.new()
	drain.profile.extra_drain_per_second = 5.0
	assert_eq(DebugCommands.get_collision_purpose(_add_shape_to(drain)), &"sanity_drain")


func test_other_shapes_keep_project_color() -> void:
	assert_eq(DebugCommands.get_collision_purpose(_add_shape_to(Area3D.new())), &"")
	assert_eq(DebugCommands.get_collision_purpose(_add_shape_to(StaticBody3D.new())), &"")
	assert_true(DebugCommands.COLLISION_COLORS.has(&"dialogue") and DebugCommands.COLLISION_COLORS.has(&"interaction"))
#endregion


#region Helpers
func _add_shape_to(parent: Node3D) -> CollisionShape3D:
	autofree(parent)
	var shape: CollisionShape3D = CollisionShape3D.new()
	parent.add_child(shape)
	return shape
#endregion
