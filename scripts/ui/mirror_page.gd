# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Mirror tab of [PlayerBook]: player as they are now, w/ hole where a part was traded away.
## 1 arm gets darker /open debt, whoever it is to.
## Dialogue takes part w/ [code]set_fact("lost.<part>")[/code], see part_colors for parts.
class_name MirrorPage
extends CenterContainer

## Part > colors it has on player sprite, those pixels are gone once it is lost.
## ⚠ Max 8 colors in total, see mirror.gdshader. Needs lossless sprite import, lossy shifts colors.
@export var part_colors: Dictionary[String, PackedColorArray] = {
	"face": PackedColorArray([Color("5fcde4")]),
	"hand": PackedColorArray([Color("951799"), Color("af1ab2")]),
	"voice": PackedColorArray([Color("df7126"), Color("b35b20")]),
}

## Colors of arm that darkens. ⚠ Max 2, see mirror.gdshader.
@export var debt_colors: PackedColorArray = PackedColorArray([Color("6abe30"), Color("99e550")])
## Open debts that make arm fully dark, same as bankruptcy.
@export var full_debt: int = 3

@onready var _reflection: AnimatedSprite2D = %Reflection


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)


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
			Log.error("fact '%s' but mirror has no part '%s', add it to part_colors" % [key, part])
	return colors


func get_total_debt() -> int:
	var total: int = 0
	for key: String in GameState.get_all_facts():
		if key.begins_with(SaveKeys.DEBT_FACT_PREFIX):
			total += GameState.get_fact(key)
	return total


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	var sprite_frames: SpriteFrames = _find_player_sprite_frames()
	if not sprite_frames:
		Log.error("%s: no player w/ sprite, mirror stays empty" % name)
		return
	_reflection.sprite_frames = sprite_frames
	_reflection.play(Animations.IDLE)
	var colors: PackedColorArray = get_lost_colors()
	var shader_material: ShaderMaterial = _reflection.material as ShaderMaterial
	shader_material.set_shader_parameter(&"lost_colors", colors)
	shader_material.set_shader_parameter(&"lost_count", colors.size())
	shader_material.set_shader_parameter(&"debt_colors", debt_colors)
	shader_material.set_shader_parameter(&"debt", minf(float(get_total_debt()) / full_debt, 1.0))


# from player ∴ mirror follows when sprite changes
func _find_player_sprite_frames() -> SpriteFrames:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api:
		return null
	var sprite: Node = Component.find_descendant_of_type(api.body, AnimatedSprite3D if api.body is Node3D else AnimatedSprite2D)
	return AnimationComponent.get_sprite_frames(sprite) if sprite else null
