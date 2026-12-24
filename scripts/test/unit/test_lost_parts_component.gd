# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [LostPartsComponent] cuts traded away parts from player sprite + puts them back. Running w/o hand spills.
extends GameIsolatedTest

const PLAYER_SCENE_PATH: String = "res://mods/core/base/entities/player.tscn"

var _component: LostPartsComponent
var _sprite: AnimatedSprite3D
var _movement: Movement3DComponent
var _inventory: InventoryComponent
var _whole_sprite_frames: SpriteFrames


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	# from real player ∴ its sheets + their import are tested too
	var player: Node = autofree((load(PLAYER_SCENE_PATH) as PackedScene).instantiate())
	_whole_sprite_frames = AnimationComponent.get_sprite_frames(Component.find_descendant_of_type(player, AnimatedSprite3D))
	_sprite = AnimatedSprite3D.new()
	_sprite.sprite_frames = _whole_sprite_frames
	add_child_autofree(_sprite)
	_component = LostPartsComponent.new()
	_component.sprite = _sprite
	# not in tree ∴ their own setup doesnt run
	_movement = autofree(Movement3DComponent.new())
	_component.movement_component = _movement
	_inventory = autofree(InventoryComponent.new())
	_component.inventory = _inventory
	add_child_autofree(_component)
	# _on_setup is deferred
	await wait_process_frames(2)
#endregion


#region Tests
func test_nothing_lost_keeps_sprite() -> void:
	assert_eq(_component.get_lost_colors().size(), 0)
	assert_eq(_sprite.sprite_frames, _whole_sprite_frames)


# fails when 1 of these sheets is imported lossy again
func test_lost_hand_is_gone_from_sprite() -> void:
	GameState.set_fact(SaveKeys.LOST_HAND_FACT)
	for animation: StringName in [Animations.IDLE, Animations.WALK, Animations.RUN, Animations.JUMP, Animations.LAND]:
		assert_gt(_count_hand_pixels(_whole_sprite_frames, animation), 0, "%s has hand" % animation)
		assert_eq(_count_hand_pixels(_sprite.sprite_frames, animation), 0, "%s lost it" % animation)


func test_returned_hand_is_back_on_sprite() -> void:
	GameState.set_fact(SaveKeys.LOST_HAND_FACT)
	assert_ne(_sprite.sprite_frames, _whole_sprite_frames)
	GameState.set_fact(SaveKeys.LOST_HAND_FACT, false)
	assert_eq(_sprite.sprite_frames, _whole_sprite_frames)


func test_animation_goes_on_after_losing_part() -> void:
	_sprite.play(Animations.RUN)
	GameState.set_fact(SaveKeys.LOST_HAND_FACT)
	assert_eq(_sprite.animation, Animations.RUN)
	assert_true(_sprite.is_playing())


func test_only_running_without_hand_spills() -> void:
	var water: ItemData = ItemData.new()
	water.spills_one_handed = true
	var stone: ItemData = ItemData.new()
	_inventory.add_inventory_item(water)
	_inventory.add_inventory_item(stone)
	_movement.ground_motion_changed.emit(Animations.RUN)
	assert_true(_inventory.has_inventory_item(water), "2 hands")
	GameState.set_fact(SaveKeys.LOST_HAND_FACT)
	_movement.ground_motion_changed.emit(Animations.WALK)
	assert_true(_inventory.has_inventory_item(water), "walks")
	watch_signals(_inventory)
	_movement.ground_motion_changed.emit(Animations.RUN)
	assert_false(_inventory.has_inventory_item(water), "ran")
	assert_true(_inventory.has_inventory_item(stone), "stone cant spill")
	assert_signal_emitted(_inventory.item_spilled)


func test_carried_water_never_spills() -> void:
	var water: ItemData = ItemData.new()
	water.spills_one_handed = true
	_inventory.add_inventory_item(water)
	GameState.set_fact(SaveKeys.LOST_HAND_FACT)
	GameState.set_fact(SaveKeys.BARK_CARRIES_FACT)
	_movement.landed.emit(Animations.RUN)
	assert_true(_inventory.has_inventory_item(water))


func test_unknown_part_errors() -> void:
	GameState.set_fact(SaveKeys.LOST_FACT_PREFIX + "tail")
	assert_push_error("tail")
	assert_eq(_sprite.sprite_frames, _whole_sprite_frames)
#endregion


#region Helpers
func _count_hand_pixels(sprite_frames: SpriteFrames, animation: StringName) -> int:
	var hand_colors: Array[int] = []
	for color: Color in _component.part_colors["hand"]:
		hand_colors.append(color.to_rgba32())
	var count: int = 0
	for index: int in sprite_frames.get_frame_count(animation):
		var image: Image = sprite_frames.get_frame_texture(animation, index).get_image()
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).to_rgba32() in hand_colors:
					count += 1
	return count
#endregion
