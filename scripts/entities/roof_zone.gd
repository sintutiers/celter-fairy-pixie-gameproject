# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Zone under roofs: while player is inside, roofs dissolve in dither dots ∴ camera sees room below.
## Shape it to space under roofs. On ready each roof gets own material w/ roof_dither.gdshader
## (albedo from its [StandardMaterial3D]) + moves to ROOF_LAYER: player still bumps it, camera spring arm
## (mask = world only) never does ∴ camera doesnt snap close under low roof.
class_name RoofZone
extends PlayerZone

## Physics layer 6 ("roof"). Player body has it in mask, camera spring arm not.
const ROOF_LAYER: int = 1 << 5
const ROOF_SHADER: Shader = preload("res://scripts/entities/roof_dither.gdshader")

@export var roofs: Array[CSGPrimitive3D] = []
## Seconds roof takes to dissolve/come back, 0 = pops instantly.
@export var fade_seconds: float = 0.3
## Off = shadow dissolves w/ roof ∴ light falls into room.
@export var keeps_shadow: bool = true

var _roof_fade: float = 0.0
var _fade_tween: Tween


func _ready() -> void:
	super()
	if roofs.is_empty():
		Log.error("%s: no roofs, zone does ∅" % name)
	for roof: CSGPrimitive3D in roofs:
		_setup_roof(roof)


func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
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
	for roof: CSGPrimitive3D in roofs:
		var dither_material: ShaderMaterial = roof.material_override as ShaderMaterial
		if dither_material:
			dither_material.set_shader_parameter(&"roof_fade", fade)
