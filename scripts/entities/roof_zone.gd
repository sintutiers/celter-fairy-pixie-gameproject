# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shape it to space under roofs: while player is inside, roofs turn into dither dots ∴ camera sees room below, roof stays readable.
## Moves roofs to ROOF_LAYER ∴ camera spring arm never bumps them, player still does.
class_name RoofZone
extends PlayerZone

## Physics layer 6 ("roof"), in mask of player body, not of camera spring arm.
const ROOF_LAYER: int = 1 << 5
const ROOF_SHADER: Shader = preload("res://scripts/entities/roof_dither.gdshader")

@export var roofs: Array[CSGPrimitive3D] = []
## 0 = pops instantly.
@export var fade_seconds: float = 0.3
## Part of dots gone around player, 1 = roof fully gone there.
@export_range(0.0, 1.0) var hole_near: float = 0.85
## Part of dots gone in rest of roof, 0 = solid.
@export_range(0.0, 1.0) var hole_far: float = 0.4
## Meters around line from camera to player.
@export var hole_radius: float = 3.0
## Off = light falls into room.
@export var keeps_shadow: bool = true

var _roof_fade: float = 0.0
var _fade_tween: Tween
var _player: Node3D


func _ready() -> void:
	super()
	if roofs.is_empty():
		Log.error("%s: no roofs, zone does ∅" % name)
	for roof: CSGPrimitive3D in roofs:
		_setup_roof(roof)
	set_process(false)


# hole follows player, also while roof fades back in
func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_set_roofs_parameter(&"player_position", _player.global_position)


func _on_player_entered(body: Node3D, _api: PlayerApi) -> void:
	_player = body
	set_process(true)
	_fade_roofs_to(1.0)


func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	_fade_roofs_to(0.0)


func _setup_roof(roof: CSGPrimitive3D) -> void:
	var standard_material: StandardMaterial3D = roof.material as StandardMaterial3D
	if not standard_material:
		Log.error("%s: roof %s needs StandardMaterial3D for its color" % [name, roof.name])
		return
	var dither_material: ShaderMaterial = ShaderMaterial.new()
	dither_material.shader = ROOF_SHADER
	dither_material.set_shader_parameter(&"albedo", standard_material.albedo_color)
	dither_material.set_shader_parameter(&"keeps_shadow", keeps_shadow)
	dither_material.set_shader_parameter(&"hole_near", hole_near)
	dither_material.set_shader_parameter(&"hole_far", hole_far)
	dither_material.set_shader_parameter(&"hole_radius", hole_radius)
	roof.material_override = dither_material
	roof.collision_layer = ROOF_LAYER


func _fade_roofs_to(target: float) -> void:
	if _fade_tween:
		_fade_tween.kill()
	if fade_seconds <= 0.0:
		_set_roof_fade(target)
		return
	_fade_tween = create_tween()
	# remaining distance ∴ leaving halfway fades back in same speed
	_fade_tween.tween_method(_set_roof_fade, _roof_fade, target, fade_seconds * absf(target - _roof_fade))


func _set_roof_fade(fade: float) -> void:
	_roof_fade = fade
	_set_roofs_parameter(&"roof_fade", fade)
	if fade <= 0.0:
		set_process(false)


func _set_roofs_parameter(parameter: StringName, value: Variant) -> void:
	for roof: CSGPrimitive3D in roofs:
		var dither_material: ShaderMaterial = roof.material_override as ShaderMaterial
		if dither_material:
			dither_material.set_shader_parameter(parameter, value)
