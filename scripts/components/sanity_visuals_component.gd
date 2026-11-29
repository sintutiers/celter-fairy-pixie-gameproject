# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows sanity loss on screen: tints, tilts, splits colors, darkens + warps view /sanity zone
## + shakes 3D camera + narrows its view. Grain + light vignette stay on at full sanity, see shader.
## All of it scaled by Sanity Effects option, 0 = off, see [method GameSettings.get_sanity_effects_scale].
## Listens to [signal SanityComponent.zone_changed] ∴ meter knows ∅ about visuals.
## Sound + enemy reactions belong in their own listeners, not here.
## @experimental: Placeholder look until art direction is decided.
class_name SanityVisualsComponent
extends Component

const SHADER: Shader = preload("res://scripts/components/sanity_visuals.gdshader")

## Effect strength (0 to 1) /zone, index = [member SanityComponent.zone].
## Needs [member SanityComponent.thresholds] size + 1 entries.
@export var strength_per_zone: PackedFloat32Array = PackedFloat32Array([1.0, 0.6, 0.3, 0.0])
## Seconds to fade from one zone strength to next.
@export var fade_time: float = 1.5
## How far camera sways at full strength, in metres. 0 = no shake.
@export var shake_distance: float = 0.04
## Higher = faster sway.
@export var shake_speed: float = 5.0
## Camera FOV multiplier at full strength. < 1 = view closes in. 1 = off.
@export_range(0.5, 1.0, 0.01) var fov_scale: float = 0.9

var sanity_component: SanityComponent
## Sway added on top of zone sway, in metres. Set by [ThreatFeedbackComponent]. 0 = none.
var extra_shake_distance: float = 0.0:
	set(value):
		extra_shake_distance = value
		if value > 0.0:
			set_process(true)
## FOV multiplier on top of zone fov. Set by [ThreatFeedbackComponent]. 1 = none.
var extra_fov_scale: float = 1.0:
	set(value):
		extra_fov_scale = value
		if value != 1.0:
			set_process(true)

var _camera: Camera3D
var _base_fov: float

var _material: ShaderMaterial = ShaderMaterial.new()
var _tween: Tween
var _rect: ColorRect = ColorRect.new()
var _effects_scale: float = 1.0


func _on_ready() -> void:
	_material.shader = SHADER
	# unset parameter reads back as null, _process needs number
	_material.set_shader_parameter(&"strength", 0.0)
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer: CanvasLayer = CanvasLayer.new()
	# over world, under HUD (layer 1) + dialogue balloon (layer 100)
	layer.layer = 0
	layer.add_child(_rect)
	add_child(layer)


func _on_setup() -> void:
	if not _require_dependencies({ "sanity_component": sanity_component }):
		return
	if strength_per_zone.size() != sanity_component.thresholds.size() + 1:
		Log.error(
			"%s: strength_per_zone needs %d entries, has %d"
			% [name, sanity_component.thresholds.size() + 1, strength_per_zone.size()],
		)
		return
	_read_effects_scale()
	_material.set_shader_parameter(&"strength", strength_per_zone[sanity_component.zone] * _effects_scale)
	sanity_component.zone_changed.connect(_on_sanity_zone_changed)


# options only change in pause menu ∴ read again on unpause
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and sanity_component:
		_read_effects_scale()
		_on_sanity_zone_changed(sanity_component.zone)


func _read_effects_scale() -> void:
	_effects_scale = GameSettings.get_sanity_effects_scale()
	# 0 also drops grain + base vignette, not only zone strength
	_rect.visible = _effects_scale > 0.0


# through camera offsets, not transform: camera addon owns transform
# + only writes offsets while blending between cameras
func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return
	# camera addon writes fov only on camera switch ∴ base read once /camera
	if camera != _camera:
		_camera = camera
		_base_fov = camera.fov
	var strength: float = _material.get_shader_parameter(&"strength")
	camera.fov = _base_fov * lerpf(1.0, fov_scale, strength) * extra_fov_scale
	var reach: float = shake_distance * strength + extra_shake_distance
	var time: float = Time.get_ticks_msec() / 1000.0 * shake_speed
	# two speeds that never line up ∴ sway doesnt visibly repeat
	camera.h_offset = sin(time) * reach
	camera.v_offset = sin(time * 1.3) * reach
	# sleeps at full sanity once offsets + fov are back, zone change wakes it
	var has_extras: bool = extra_shake_distance > 0.0 or extra_fov_scale != 1.0
	set_process(strength > 0.0 or has_extras or (_tween != null and _tween.is_running()))


func _on_sanity_zone_changed(zone: int) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(
		_material,
		"shader_parameter/strength",
		strength_per_zone[zone] * _effects_scale,
		fade_time,
	)
	set_process(true)
