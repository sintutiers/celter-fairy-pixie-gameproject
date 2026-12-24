# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Mirror tab of [PlayerBook]: player as they are now, w/ hole where a part was traded away, see [LostPartsComponent].
## 1 arm gets darker /open debt, whoever it is to.
class_name MirrorPage
extends CenterContainer

## Colors of arm that darkens. ⚠ Max 2, see mirror.gdshader.
@export var debt_colors: PackedColorArray = PackedColorArray([Color("6abe30"), Color("99e550")])
## Open debts that make arm fully dark, same as bankruptcy.
@export var full_debt: int = 3

@onready var _reflection: AnimatedSprite2D = %Reflection


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)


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
	var shader_material: ShaderMaterial = _reflection.material as ShaderMaterial
	shader_material.set_shader_parameter(&"debt_colors", debt_colors)
	shader_material.set_shader_parameter(&"debt", minf(float(get_total_debt()) / full_debt, 1.0))


# from player ∴ mirror follows when sprite changes
func _find_player_sprite_frames() -> SpriteFrames:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api:
		return null
	var sprite: Node = Component.find_descendant_of_type(api.body, AnimatedSprite3D if api.body is Node3D else AnimatedSprite2D)
	return AnimationComponent.get_sprite_frames(sprite) if sprite else null
