# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [TreeRot] reads rot from tree quest stage on load ∴ rotten tree stays rotten after reload.
## Glow is checked ∵ rot_line lives in renderer. Quest is fact ∴ [GameIsolatedTest].
extends GameIsolatedTest

const QUEST_ID: String = "feed_tree"
const GLOW_ENERGY: float = 1.0


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
#endregion


#region Tests
func test_glow_fades_with_watered_roots_on_load() -> void:
	GameState.set_fact(QuestData.get_stage_fact_key(QUEST_ID), 2)
	var rot: TreeRot = _add_tree_rot()
	var expected_rot: float = lerpf(rot.start_rot, 1.0, 1.0 / rot.tasks)
	assert_almost_eq(rot.glow.light_energy, GLOW_ENERGY * (1.0 - expected_rot), 0.001, "1 of 3 roots")


func test_dead_tree_has_no_glow() -> void:
	GameState.set_fact(QuestData.get_stage_fact_key(QUEST_ID), 4)
	assert_almost_eq(_add_tree_rot().glow.light_energy, 0.0, 0.001)
#endregion


#region Helpers
func _add_tree_rot() -> TreeRot:
	var tree: Node3D = Node3D.new()
	var visual: Node3D = Node3D.new()
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.material_override = ShaderMaterial.new()
	visual.add_child(part)
	tree.add_child(visual)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_energy = GLOW_ENERGY
	tree.add_child(glow)
	var rot: TreeRot = TreeRot.new()
	rot.visual = visual
	rot.glow = glow
	tree.add_child(rot)
	add_child_autofree(tree)
	return rot
#endregion
