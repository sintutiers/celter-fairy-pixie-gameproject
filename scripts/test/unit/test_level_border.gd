# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [LevelBorder] styles on 20 x 20 m level around origin: border at 10, loop jumps at 10 + get_loop_distance().
extends GameIsolatedTest

const HALF_LEVEL: float = 10.0

var _player: PlayerBody
var _border: LevelBorder
var _ground: CSGBox3D
var _wall: CSGBox3D


#region Setup/Teardown
func before_each() -> void:
	super()
	_player = add_test_player()
#endregion


#region Tests
func test_walls_style_changes_nothing() -> void:
	_add_border(LevelBorder.Style.WALLS)
	assert_eq(_border.get_child_count(), 0)
	assert_false(_wall.is_queued_for_deletion())
	assert_eq(_ground.size.x, HALF_LEVEL * 2.0)


func test_blocks_replace_walls_without_mist() -> void:
	_add_border(LevelBorder.Style.BLOCKS)
	assert_true(_wall.is_queued_for_deletion())
	assert_eq((_border.get_node("Blocks") as StaticBody3D).collision_layer, LevelBorder.WORLD_LAYER)
	assert_false(_border.is_physics_processing())


func test_loop_jumps_back_1_repeat_on_every_side() -> void:
	_add_border(LevelBorder.Style.LOOP)
	var past_loop: float = HALF_LEVEL + _border.get_loop_distance() + 0.5
	for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_player.global_position = direction * past_loop
		await wait_physics_frames(2)
		assert_almost_eq(_player.global_position, direction * (past_loop - _border.repeat_distance), Vector3.ONE * 0.01)


func test_blocks_look_same_after_loop() -> void:
	_add_border(LevelBorder.Style.LOOP)
	var spots: Array[Vector3] = _get_block_spots()
	var loop_spot: Vector3 = Vector3.LEFT * (HALF_LEVEL + _border.get_loop_distance())
	var seen: Array[Vector3] = spots.filter(
		func(spot: Vector3) -> bool:
			return spot.distance_to(loop_spot) < _border.mist_view_distance - 2.0,
	)
	assert_gt(seen.size(), 0)
	for spot: Vector3 in seen:
		var copy: Vector3 = spot + Vector3.RIGHT * _border.repeat_distance
		assert_true(
			spots.any(
				func(other: Vector3) -> bool:
					return other.is_equal_approx(copy),
			),
			"block at %s has copy" % spot,
		)


func test_low_sanity_comes_in_on_other_side() -> void:
	_add_border(LevelBorder.Style.LOOP)
	_border.swaps_sides_at_sanity_stage = 3
	_player.api.sanity.value = 1.0
	_player.global_position = Vector3.LEFT * (HALF_LEVEL + _border.get_loop_distance() + 0.5)
	await wait_physics_frames(2)
	assert_gt(_player.global_position.x, HALF_LEVEL + _border.mist_view_distance - 0.5, "east, level still out of sight")
	assert_lt(_player.global_position.x, HALF_LEVEL + _border.get_loop_distance(), "doesnt jump again")


func test_mist_drain_is_gone_back_inside() -> void:
	_add_border(LevelBorder.Style.SANITY_MIST)
	var normal_drain: float = _player.api.sanity.drain_per_second
	_player.global_position = Vector3.LEFT * (HALF_LEVEL + 20.0)
	await wait_physics_frames(2)
	assert_gt(_player.api.sanity.drain_per_second, normal_drain)
	_player.global_position = Vector3.ZERO
	await wait_physics_frames(2)
	assert_almost_eq(_player.api.sanity.drain_per_second, normal_drain, 0.001)


func test_turn_around_ends_where_player_left() -> void:
	_add_border(LevelBorder.Style.TURN_AROUND)
	_player.global_position = Vector3(-9, 0, 3)
	await wait_physics_frames(2)
	_player.global_position = Vector3.LEFT * (HALF_LEVEL + _border.turn_around_at + 1.0)
	await wait_seconds(0.3)
	autofree(get_node("StageFade"))
	assert_almost_eq(_player.global_position, Vector3(-9, 0, 3), Vector3.ONE * 0.01)


func test_mist_leaves_level_environment_alone() -> void:
	_add_border(LevelBorder.Style.LOOP)
	var level_environment: Environment = _border.get_meta(&"level_environment")
	_player.global_position = Vector3.LEFT * (HALF_LEVEL + 20.0)
	await wait_physics_frames(2)
	assert_almost_eq(_border.world_environment.environment.fog_depth_end, _border.mist_view_distance, 0.01)
	assert_eq(level_environment.fog_depth_end, 65.0)


func test_open_fog_can_change_while_level_runs() -> void:
	_add_border(LevelBorder.Style.LOOP)
	_border.open_fog_depth_end = 40.0
	await wait_physics_frames(2)
	assert_almost_eq(_border.world_environment.environment.fog_depth_end, 40.0, 0.01)


func test_only_end_at_border_runs_on() -> void:
	var box: CSGBox3D = _add_box(Vector3(8, 2, 1), Vector3(-6, 1, 0))
	_add_border(LevelBorder.Style.LOOP, [box])
	var rows: Array[Node] = _border.find_children("*", "CSGBox3D", false, false)
	assert_eq(rows.size(), 1, "only west end")
	var row: CSGBox3D = rows[0] as CSGBox3D
	assert_lt(row.global_position.x - row.size.x / 2.0, -HALF_LEVEL - _border.get_loop_distance() - _border.mist_view_distance)
#endregion


#region Helpers
func _add_border(style: LevelBorder.Style, runs_on: Array[CSGBox3D] = []) -> void:
	_ground = _add_box(Vector3(HALF_LEVEL * 2.0, 1, HALF_LEVEL * 2.0), Vector3.ZERO)
	_wall = _add_box(Vector3(1, 12, HALF_LEVEL * 2.0), Vector3(-HALF_LEVEL, 6, 0))
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = Environment.new()
	world_environment.environment.fog_enabled = true
	world_environment.environment.fog_mode = Environment.FOG_MODE_DEPTH
	world_environment.environment.fog_depth_end = 65.0
	add_child_autofree(world_environment)
	_border = LevelBorder.new()
	_border.set_meta(&"level_environment", world_environment.environment)
	_border.style = style
	_border.ground = _ground
	_border.walls = [_wall]
	_border.runs_on = runs_on
	_border.world_environment = world_environment
	_border.block_material = StandardMaterial3D.new()
	_border.turn_around_fade_seconds = 0.05
	add_child_autofree(_border)


func _add_box(size: Vector3, spot: Vector3) -> CSGBox3D:
	var box: CSGBox3D = CSGBox3D.new()
	box.size = size
	add_child_autofree(box)
	box.global_position = spot
	return box


func _get_block_spots() -> Array[Vector3]:
	var body: StaticBody3D = _border.get_node("Blocks") as StaticBody3D
	var spots: Array[Vector3] = []
	for shape_owner: int in body.get_shape_owners():
		spots.append(body.shape_owner_get_transform(shape_owner).origin)
	return spots
#endregion
