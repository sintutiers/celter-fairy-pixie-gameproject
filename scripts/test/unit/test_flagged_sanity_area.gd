# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [FlaggedSanityArea] is only on between its 2 flags.
extends GameIsolatedTest

# uid:// key is used as is ∴ needs no real level scene
const LEVEL_PATH: String = "uid://test_level"
const ON_FLAG: String = "test.root_open"
const OFF_FLAG: String = "thing.test_root"


func test_area_is_on_between_flags() -> void:
	GameState.start_game()
	GameState.set_current_level_path(LEVEL_PATH)
	var ground: Node3D = Node3D.new()
	var area: FlaggedSanityArea = FlaggedSanityArea.new()
	area.collision_mask = PlayerZone.PLAYER_LAYER
	area.on_flag = ON_FLAG
	area.off_flag = OFF_FLAG
	area.ground = ground
	area.add_child(CollisionShape3D.new())
	area.add_child(ground)
	add_child_autofree(area)
	await wait_physics_frames(1)
	assert_false(area.monitoring, "no flag yet")
	assert_false(ground.visible, "no flag yet")
	GameState.set_level_flag(LEVEL_PATH, ON_FLAG)
	await wait_physics_frames(1)
	assert_true(area.monitoring, "root is open")
	assert_true(ground.visible, "root is open")
	GameState.set_level_flag(LEVEL_PATH, OFF_FLAG)
	await wait_physics_frames(1)
	assert_false(area.monitoring, "root drank")
	assert_false(ground.visible, "root drank")
