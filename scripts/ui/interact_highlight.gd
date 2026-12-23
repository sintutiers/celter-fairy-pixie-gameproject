# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Lights up + pulses thing interact press would run, see [member InteractionComponent.nearest_interactable].
## Meshes/CSG get glow + stencil outline as material_overlay. Sprites get brighter ∵ overlay on
## sprite quad lights whole rectangle. Only visuals scale ∴ interaction zone + bodies keep their size.
## @experimental: Placeholder look until art direction is decided.
class_name InteractHighlight
extends Node

enum Style { NONE, GLOW, OUTLINE, PULSE }

@export var style: Style = Style.OUTLINE:
	set(value):
		_unlight_target()
		style = value
		_light_target()
@export var glow_material: Material
@export var outline_material: Material
## Sprite color multiplier while lit.
@export var sprite_brightness: float = 1.6
## Extra scale at pulse peak, 0.08 = 8% bigger.
@export var pulse_scale: float = 0.08
## Pulses /second.
@export var pulse_speed: float = 1.5

var _interaction: InteractionComponent
var _target: InteractableThing
var _pulse_time: float = 0.0
# relative to target, taken when lit
var _pulse_offsets: Dictionary[GeometryInstance3D, Transform3D] = {}
var _original_overlays: Dictionary[GeometryInstance3D, Material] = {}
var _original_modulates: Dictionary[SpriteBase3D, Color] = {}


func _ready() -> void:
	_interaction = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	if not _interaction:
		Log.error("%s: no player with InteractionComponent in scene" % name)
		set_process(false)
		return
	if not glow_material or not outline_material:
		Log.error("%s: needs glow_material + outline_material" % name)
	_interaction.nearest_interactable_changed.connect(_on_nearest_interactable_changed)
	_on_nearest_interactable_changed(_interaction.nearest_interactable)


# only runs while thing pulses
func _process(delta: float) -> void:
	_pulse_time += delta
	var wave: float = 0.5 + 0.5 * sin(_pulse_time * TAU * pulse_speed)
	_scale_target_visuals(1.0 + pulse_scale * wave)


func _on_nearest_interactable_changed(thing: InteractableThing) -> void:
	_unlight_target()
	_target = thing
	_light_target()


func _light_target() -> void:
	set_process(_target != null and style == Style.PULSE)
	if not _target:
		return
	# freed thing (free_after) never gets unlit
	_target.tree_exiting.connect(_forget_target)
	match style:
		Style.GLOW:
			_set_target_overlays(glow_material)
		Style.OUTLINE:
			_set_target_overlays(outline_material)
		Style.PULSE:
			_pulse_time = 0.0
			for geometry: GeometryInstance3D in _target.find_children("*", "GeometryInstance3D", true, false):
				_pulse_offsets[geometry] = _target.global_transform.affine_inverse() * geometry.global_transform


func _unlight_target() -> void:
	if not _target:
		return
	_target.tree_exiting.disconnect(_forget_target)
	for geometry: GeometryInstance3D in _original_overlays:
		geometry.material_overlay = _original_overlays[geometry]
	for sprite: SpriteBase3D in _original_modulates:
		sprite.modulate = _original_modulates[sprite]
	_scale_target_visuals(1.0)
	_original_overlays.clear()
	_original_modulates.clear()
	_pulse_offsets.clear()


func _set_target_overlays(material: Material) -> void:
	for node: Node in _target.find_children("*", "GeometryInstance3D", true, false):
		# overlay would draw on every particle
		if node is Label3D or node is CPUParticles3D:
			continue
		if node is SpriteBase3D:
			var sprite: SpriteBase3D = node as SpriteBase3D
			var color: Color = sprite.modulate
			_original_modulates[sprite] = color
			sprite.modulate = Color(color * sprite_brightness, color.a)
			continue
		var geometry: GeometryInstance3D = node as GeometryInstance3D
		_original_overlays[geometry] = geometry.material_overlay
		geometry.material_overlay = material


func _forget_target() -> void:
	_target.tree_exiting.disconnect(_forget_target)
	_original_overlays.clear()
	_original_modulates.clear()
	_pulse_offsets.clear()
	_target = null
	set_process(false)


# parents come before children ∴ child is placed after its scaled parent moved
func _scale_target_visuals(factor: float) -> void:
	var pulse_transform: Transform3D = _target.global_transform.scaled_local(Vector3.ONE * factor)
	for geometry: GeometryInstance3D in _pulse_offsets:
		geometry.global_transform = pulse_transform * _pulse_offsets[geometry]
