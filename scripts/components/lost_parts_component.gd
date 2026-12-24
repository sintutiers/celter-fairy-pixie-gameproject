# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Player without parts they traded away: gone from sprite, [MirrorPage] shows same sprite.
## Dialogue takes part w/ [code]set_fact("lost.<part>")[/code], gives it back w/ false.
## Running w/o hand spills what needs 2, see [member ItemData.spills_one_handed].
class_name LostPartsComponent
extends Component

## Part > colors it has on player sprite, those pixels are gone once it is lost.
## ⚠ Exact match, needs lossless sprite import.
@export var part_colors: Dictionary[String, PackedColorArray] = {
	"face": PackedColorArray([Color("5fcde4"), Color("5fb4d9")]),
	"hand": PackedColorArray([Color("951799"), Color("af1ab2"), Color("76428a"), Color("674085")]),
	"voice": PackedColorArray([Color("df7126"), Color("b35b20"), Color("c46423")]),
}

## [AnimatedSprite3D]/[AnimatedSprite2D], they share no base class.
var sprite: Node
var movement_component: PlatformerMovementBase
var inventory: InventoryComponent

var _whole_sprite_frames: SpriteFrames


## Copy of texture w/o pixels in those colors.
static func cut_colors_from_texture(texture: Texture2D, colors: PackedColorArray) -> ImageTexture:
	var lost: Dictionary[int, bool] = { }
	for color: Color in colors:
		lost[color.to_abgr32()] = true
	# own copy: headless hands out image texture itself uses ∴ cutting it would cut whole sprite too
	var image: Image = texture.get_image().duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	# bytes ∵ get_pixel /pixel is too slow for every sheet at once
	var pixels: PackedByteArray = image.get_data()
	for offset: int in range(0, pixels.size(), 4):
		if lost.has(pixels.decode_u32(offset)):
			pixels.encode_u32(offset, 0)
	image.set_data(image.get_width(), image.get_height(), image.has_mipmaps(), Image.FORMAT_RGBA8, pixels)
	return ImageTexture.create_from_image(image)


## Colors of every lost part. Pushes error for lost part ∅ in part_colors.
func get_lost_colors() -> PackedColorArray:
	var colors: PackedColorArray = PackedColorArray()
	for key: String in GameState.get_all_facts():
		if not key.begins_with(SaveKeys.LOST_FACT_PREFIX) or not GameState.get_fact(key):
			continue
		var part: String = key.trim_prefix(SaveKeys.LOST_FACT_PREFIX)
		if part_colors.has(part):
			colors.append_array(part_colors[part])
		else:
			Log.error("fact '%s' but player has no part '%s', add it to part_colors" % [key, part])
	return colors


func _on_setup() -> void:
	var dependencies: Dictionary = { "sprite": sprite, "movement_component": movement_component, "inventory": inventory }
	if not _require_dependencies(dependencies):
		return
	movement_component.ground_motion_changed.connect(_on_moved)
	movement_component.landed.connect(_on_moved)
	movement_component.dashed.connect(_on_moved.bind(Animations.RUN))
	_whole_sprite_frames = AnimationComponent.get_sprite_frames(sprite)
	# AnimationComponent reports missing one
	if not _whole_sprite_frames:
		return
	GameState.events.fact_changed.connect(_on_fact_changed)
	_update_sprite_parts()


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key.begins_with(SaveKeys.LOST_FACT_PREFIX):
		_update_sprite_parts()


func _on_moved(motion: StringName) -> void:
	if motion == Animations.RUN and GameState.get_fact(SaveKeys.LOST_HAND_FACT) and not GameState.get_fact(SaveKeys.BARK_CARRIES_FACT):
		inventory.spill_items()


func _update_sprite_parts() -> void:
	var colors: PackedColorArray = get_lost_colors()
	var sprite_frames: SpriteFrames = _whole_sprite_frames if colors.is_empty() else _make_sprite_frames_without(colors)
	AnimationComponent.replace_sprite_frames(sprite, sprite_frames)


# each sheet is cut once, frames are regions of it
func _make_sprite_frames_without(colors: PackedColorArray) -> SpriteFrames:
	var sprite_frames: SpriteFrames = _whole_sprite_frames.duplicate() as SpriteFrames
	var cut_sheets: Dictionary[Texture2D, Texture2D] = { }
	for animation: StringName in sprite_frames.get_animation_names():
		for index: int in sprite_frames.get_frame_count(animation):
			var texture: Texture2D = sprite_frames.get_frame_texture(animation, index)
			var region: AtlasTexture = texture as AtlasTexture
			var sheet: Texture2D = region.atlas if region else texture
			if not cut_sheets.has(sheet):
				cut_sheets[sheet] = cut_colors_from_texture(sheet, colors)
			var cut_texture: Texture2D = cut_sheets[sheet]
			if region:
				region = region.duplicate() as AtlasTexture
				region.atlas = cut_sheets[sheet]
				cut_texture = region
			sprite_frames.set_frame(animation, index, cut_texture, sprite_frames.get_frame_duration(animation, index))
	return sprite_frames
