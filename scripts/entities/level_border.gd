# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## What player meets at end of level, pick w/ style. Border = edge of ground, everything outside is made on load ∴ editor only shows WALLS.
## LOOP = forest never ends, turn around + you are back in few steps. SANITY_MIST = LOOP that eats sanity, more further out.
## TURN_AROUND = mist fades you back to where you left. BLOCKS = rotated blocks instead of flat walls.
## Mist closes before loop jumps ∴ jump cant be seen, blocks repeat every repeat_distance for same reason.
## Room that used wall as its back needs own back wall ∵ walls are gone in every style but WALLS.
class_name LevelBorder
extends Node3D

enum Style {
	WALLS,
	LOOP,
	SANITY_MIST,
	TURN_AROUND,
	BLOCKS,
}

## Physics layer 1 ("world").
const WORLD_LAYER: int = 1
## Box of runs_on that ends this close to border runs on, other end stays.
const RUNS_ON_REACH: float = 1.5
## Meters ground goes on past last place player can see.
const GROUND_MARGIN: float = 6.0
## Things w/o fog, need instance uniform mist_amount ∴ they are gone before loop jumps, see light_beam.gdshader.
const SEEN_THROUGH_MIST_GROUP: StringName = &"seen_through_mist"

@export var style: Style = Style.LOOP
## From this sanity stage on you walk out west + come in east (+ other way), see [method PlayerApi.get_sanity_stage]. 0 = never.
## Not north/south ∵ that skips level.
@export_range(0, 3) var swaps_sides_at_sanity_stage: int = 0

@export_group("Level Parts")
@export var ground: CSGBox3D
## Only stay in WALLS.
@export var walls: Array[CSGBox3D] = []
## Boxes that end at west/east border + block way there, they go on into mist ∴ player cant walk around them.
@export var runs_on: Array[CSGBox3D] = []
## Needs depth fog.
@export var world_environment: WorldEnvironment

@export_group("Outside Blocks")
@export var block_material: StandardMaterial3D
@export var block_size: Vector3 = Vector3(1.4, 14.0, 1.4)
@export_range(0.0, 180.0) var block_max_turn_degrees: float = 180.0
## Along 1 side of square that repeats.
@export_range(1, 6) var blocks_per_repeat: int = 3
@export var repeat_distance: float = 14.0

@export_group("Mist")
## How far player still sees once mist closed.
@export var mist_view_distance: float = 20.0
## Meters outside where mist is fully closed. ⚠ Must be under mist_view_distance, else loop jump is seen.
@export var mist_closed_at: float = 12.0
## SANITY_MIST: extra drain where loop jumps, 0 at border.
@export var mist_drain_per_second: float = 15.0
## TURN_AROUND: meters outside.
@export var turn_around_at: float = 14.0
## TURN_AROUND: seconds, out + in.
@export var turn_around_fade_seconds: float = 0.5

@export_group("Edge Blocks")
## BLOCKS only.
@export var edge_block_size: Vector3 = Vector3(8.0, 14.0, 3.0)
@export_range(0.0, 30.0) var edge_block_max_turn_degrees: float = 12.0

## Mist fades from this, changes while level runs, see [ForestRot]. Starts as set in level.
var open_fog_depth_end: float

var _api: PlayerApi
var _player: Node3D
# x/z of ground before it grew
var _area: Rect2
var _row_rects: Array[Rect2] = []
# as set in level, mist fades from it
var _open_environment: Environment
var _mist_drain: float = 0.0
var _last_spot_inside: Vector3
var _is_turning_around: bool = false
# same blocks every load
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	set_physics_process(false)
	if style == Style.WALLS:
		return
	if not ground or not block_material:
		Log.error("%s: needs ground + block_material, walls stay" % name)
		return
	_random.seed = 1
	var ground_center: Vector2 = Vector2(ground.global_position.x, ground.global_position.z)
	var ground_size: Vector2 = Vector2(ground.size.x, ground.size.z)
	_area = Rect2(ground_center - ground_size / 2.0, ground_size)
	if style == Style.BLOCKS:
		_replace_walls(edge_block_size.z * 2.0)
		_add_blocks(_get_edge_transforms(), edge_block_size, block_material, WORLD_LAYER)
	elif _setup_mist():
		_replace_walls(get_loop_distance() + mist_view_distance + GROUND_MARGIN)
		# roof layer ∴ camera spring arm doesnt bump into every tree, near ones dissolve instead
		_add_blocks(_get_outside_transforms(), block_size, _make_see_through_material(), RoofZone.ROOF_LAYER)
		set_physics_process(true)


func _physics_process(_delta: float) -> void:
	var outside: Vector2 = _get_distance_outside(_player.global_position)
	var depth: float = maxf(absf(outside.x), absf(outside.y))
	if depth == 0.0:
		_last_spot_inside = _player.global_position
	_set_mist_amount(smoothstep(0.0, mist_closed_at, depth))
	if style == Style.SANITY_MIST:
		_set_mist_drain(mist_drain_per_second * minf(depth / get_loop_distance(), 1.0))
	elif style == Style.TURN_AROUND and depth > turn_around_at and not _is_turning_around:
		_turn_player_around()
	if depth > get_loop_distance():
		_loop_player(outside)


## Meters outside where player jumps back by repeat_distance. Level is out of sight before + after.
func get_loop_distance() -> float:
	return mist_view_distance + repeat_distance


#region Outside
func _replace_walls(outside_width: float) -> void:
	for wall: CSGBox3D in walls:
		wall.queue_free()
	ground.size += Vector3(outside_width, 0.0, outside_width) * 2.0
	for box: CSGBox3D in runs_on:
		_run_box_on(box, outside_width)


# straight along x ∴ it looks same after loop jump
func _run_box_on(box: CSGBox3D, outside_width: float) -> void:
	for side: float in [-0.5, 0.5]:
		var end: Vector3 = box.to_global(Vector3(box.size.x * side, 0.0, 0.0))
		var outward: float = signf(end.x - _area.get_center().x)
		var border_x: float = _area.get_center().x + outward * _area.size.x / 2.0
		if absf(border_x - end.x) > RUNS_ON_REACH:
			continue
		# starts 1 m inside box ∵ rotated end leaves gap
		var start_x: float = end.x - outward
		var length: float = absf(border_x + outward * outside_width - start_x)
		var row: CSGBox3D = CSGBox3D.new()
		row.size = Vector3(length, box.size.y, box.size.z)
		row.material = box.material
		row.use_collision = true
		add_child(row)
		row.global_position = Vector3(start_x + outward * length / 2.0, end.y, end.z)
		_row_rects.append(Rect2(row.global_position.x - length / 2.0, end.z - box.size.z / 2.0, length, box.size.z))


# grid of 1 repeat, copied over everything outside
func _get_outside_transforms() -> Array[Transform3D]:
	var cell_size: float = repeat_distance / blocks_per_repeat
	var repeated: Array[Transform3D] = []
	for _index: int in blocks_per_repeat * blocks_per_repeat:
		var offset: Vector3 = Vector3(_random.randf_range(0.2, 0.8), 0.0, _random.randf_range(0.2, 0.8)) * cell_size
		repeated.append(_get_block_transform(offset, block_size.y, block_max_turn_degrees))
	var outside: Rect2 = _area.grow(get_loop_distance() + mist_view_distance)
	var kept_free: Rect2 = _area.grow(maxf(block_size.x, block_size.z) / 2.0 + 1.0)
	var transforms: Array[Transform3D] = []
	for cell_x: int in range(floori(outside.position.x / cell_size), ceili(outside.end.x / cell_size)):
		for cell_z: int in range(floori(outside.position.y / cell_size), ceili(outside.end.y / cell_size)):
			var index: int = posmod(cell_x, blocks_per_repeat) * blocks_per_repeat + posmod(cell_z, blocks_per_repeat)
			var block: Transform3D = repeated[index].translated(Vector3(cell_x, 0.0, cell_z) * cell_size)
			if not kept_free.has_point(Vector2(block.origin.x, block.origin.z)):
				transforms.append(block)
	return transforms


# overlap by third ∴ turned ones leave ∅ gap
func _get_edge_transforms() -> Array[Transform3D]:
	# turned corner would stick into level
	var line: Rect2 = _area.grow(edge_block_size.z / 2.0 + edge_block_size.x / 2.0 * sin(deg_to_rad(edge_block_max_turn_degrees)))
	var corners: Array[Vector2] = [line.position, Vector2(line.end.x, line.position.y), line.end, Vector2(line.position.x, line.end.y)]
	var transforms: Array[Transform3D] = []
	for index: int in corners.size():
		var from: Vector2 = corners[index]
		var to: Vector2 = corners[(index + 1) % corners.size()]
		var count: int = ceili(from.distance_to(to) / (edge_block_size.x * 0.66))
		for step: int in count:
			var spot: Vector2 = from.lerp(to, float(step) / count)
			var block: Transform3D = _get_block_transform(Vector3(spot.x, 0.0, spot.y), edge_block_size.y, edge_block_max_turn_degrees)
			# sides 1 + 3 run along z
			if index % 2 == 1:
				block.basis = block.basis.rotated(Vector3.UP, PI / 2.0)
			transforms.append(block)
	return transforms


# sunk by random bit ∴ tops are uneven
func _get_block_transform(spot: Vector3, height: float, max_turn_degrees: float) -> Transform3D:
	var turn: float = deg_to_rad(_random.randf_range(-max_turn_degrees, max_turn_degrees))
	spot.y = ground.global_position.y + height * _random.randf_range(0.3, 0.5)
	return Transform3D(Basis(Vector3.UP, turn), spot)


# 1 mesh + 1 body for all ∵ there are > 1000
func _add_blocks(transforms: Array[Transform3D], size: Vector3, material: Material, layer: int) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Blocks"
	body.collision_layer = layer
	body.collision_mask = 0
	for index: int in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
		var shape_owner: int = body.create_shape_owner(body)
		body.shape_owner_set_transform(shape_owner, transforms[index])
		body.shape_owner_add_shape(shape_owner, shape)
	var blocks: MultiMeshInstance3D = MultiMeshInstance3D.new()
	blocks.multimesh = multimesh
	body.add_child(blocks)
	add_child(body)
	body.global_transform = Transform3D.IDENTITY


# player is ≈4.5 m from camera, only what is before them dissolves
func _make_see_through_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = block_material.duplicate() as StandardMaterial3D
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 2.5
	material.distance_fade_max_distance = 5.0
	return material
#endregion


#region Mist
func _setup_mist() -> bool:
	_api = PlayerApi.find_local_player_api(get_tree())
	_player = _api.body as Node3D if _api else null
	if not _player or not _api.stage or not _api.sanity:
		Log.error("%s: needs 3D player w/ SanityComponent, walls stay" % name)
		return false
	_open_environment = world_environment.environment if world_environment else null
	if not _open_environment or not _open_environment.fog_enabled or _open_environment.fog_mode != Environment.FOG_MODE_DEPTH:
		Log.error("%s: needs world_environment w/ depth fog, walls stay" % name)
		return false
	if mist_closed_at > mist_view_distance or turn_around_at > get_loop_distance():
		Log.error("%s: mist_closed_at must be under mist_view_distance, turn_around_at under %s" % [name, get_loop_distance()])
	# own copy: scene resource is kept for next load of level
	world_environment.environment = _open_environment.duplicate() as Environment
	open_fog_depth_end = _open_environment.fog_depth_end
	_last_spot_inside = _player.global_position
	return true


# 0 = as set in level, 1 = ∅ visible past mist_view_distance
func _set_mist_amount(amount: float) -> void:
	var environment: Environment = world_environment.environment
	environment.fog_density = lerpf(_open_environment.fog_density, 1.0, amount)
	environment.fog_sky_affect = lerpf(_open_environment.fog_sky_affect, 1.0, amount)
	environment.fog_depth_begin = lerpf(_open_environment.fog_depth_begin, 0.0, amount)
	environment.fog_depth_end = lerpf(open_fog_depth_end, mist_view_distance, amount)
	get_tree().call_group(SEEN_THROUGH_MIST_GROUP, &"set_instance_shader_parameter", &"mist_amount", amount)


func _set_mist_drain(drain_per_second: float) -> void:
	_api.sanity.add_extra_drain(drain_per_second - _mist_drain)
	_mist_drain = drain_per_second
#endregion


#region Moving player
# signed: negative = west/north, 0 = inside
func _get_distance_outside(spot: Vector3) -> Vector2:
	var point: Vector2 = Vector2(spot.x, spot.z)
	return point - point.clamp(_area.position, _area.end)


func _loop_player(outside: Vector2) -> void:
	var offset: Vector3 = Vector3.ZERO
	if absf(outside.x) > get_loop_distance():
		offset.x = -signf(outside.x) * (_get_swap_distance() if _can_swap_sides(outside.x) else repeat_distance)
	if absf(outside.y) > get_loop_distance():
		offset.z = -signf(outside.y) * repeat_distance
	_api.stage.teleport_player_by(offset)


# whole repeats ∴ blocks look same on other side
func _get_swap_distance() -> float:
	return floorf((_area.size.x + get_loop_distance() * 2.0) / repeat_distance) * repeat_distance


# rows of west + east dont line up ∴ player could land inside one
func _can_swap_sides(outside_x: float) -> bool:
	if swaps_sides_at_sanity_stage == 0 or _api.get_sanity_stage() < swaps_sides_at_sanity_stage:
		return false
	var landing: Vector2 = Vector2(_player.global_position.x - signf(outside_x) * _get_swap_distance(), _player.global_position.z)
	return not _row_rects.any(
		func(row: Rect2) -> bool:
			return row.grow(1.0).has_point(landing),
	)


func _turn_player_around() -> void:
	_is_turning_around = true
	await _api.stage.fade_out(turn_around_fade_seconds)
	_api.stage.teleport_player_by(_last_spot_inside - _player.global_position)
	await _api.stage.fade_in(turn_around_fade_seconds)
	_is_turning_around = false
#endregion
