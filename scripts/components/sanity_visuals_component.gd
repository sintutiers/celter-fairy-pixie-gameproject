# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows sanity loss on screen: 1 new thing /sanity zone, see sanity_visuals.gdshader. Can shake 3D camera + narrow its view too.
## Scaled by Sanity Effects option. Grain stays on at full sanity.
## ⚠ Every pcam needs [Camera3DResource], w/o one fov stays + error.
## @experimental: Placeholder look until art direction is decided.
class_name SanityVisualsComponent
extends Component

const GRAIN_SHADER: Shader = preload("res://scripts/components/sanity_grain.gdshader")

## Full screen rect w/ material of sanity_visuals.gdshader, over world + under HUD.
@export var screen_rect: ColorRect
const DEFAULT_PROFILE_ID: String = "base:sanity_visuals"
## ∅ = DEFAULT_PROFILE_ID.
@export var profile: SanityVisualsProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile
## At full strength, < 1 = view closes in.
@export_range(0.5, 1.0, 0.01) var fov_scale: float = 0.9

var sanity_component: SanityComponent
## Metres on top of zone sway, set by [ThreatFeedbackComponent].
var extra_shake_distance: float = 0.0:
	set(value):
		extra_shake_distance = value
		if value > 0.0:
			set_process(true)
## Multiplier on top of zone fov, set by [ThreatFeedbackComponent].
var extra_fov_scale: float = 1.0:
	set(value):
		extra_fov_scale = value
		if value != 1.0:
			set_process(true)

# before scaling, also holds pcams w/o resource ∴ they error once
var _base_fov_per_pcam: Dictionary[PhantomCamera3D, float] = { }
# other value on pcam = [PlayerCameraTuning]/patch wrote new base
var _written_fov_per_pcam: Dictionary[PhantomCamera3D, float] = { }

var _material: ShaderMaterial
# replaces _material at strength 0 ∵ that one copies whole screen every frame
var _grain_material: ShaderMaterial = ShaderMaterial.new()
var _tween: Tween
var _effects_scale: float = 1.0


func _on_ready() -> void:
	_material = screen_rect.material as ShaderMaterial if screen_rect else null


func _on_setup() -> void:
	if not _require_dependencies({ "sanity_component": sanity_component, "screen_rect w/ ShaderMaterial": _material }):
		set_process(false)
		return
	if not sanity_component.has_one_value_per_zone(profile.strength_per_zone.size(), self, "strength_per_zone"):
		return
	_read_sanity_effects_scale()
	_material.set_shader_parameter(&"strength", profile.strength_per_zone[sanity_component.zone])
	_grain_material.shader = GRAIN_SHADER
	_grain_material.set_shader_parameter(&"grain", _material.get_shader_parameter(&"grain"))
	_use_cheapest_screen_material()
	sanity_component.zone_changed.connect(_on_sanity_zone_changed)


# options only change in pause menu
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and sanity_component:
		_read_sanity_effects_scale()
		_on_sanity_zone_changed(sanity_component.zone)


func _read_sanity_effects_scale() -> void:
	_effects_scale = GameSettings.get_sanity_effects_scale()
	_material.set_shader_parameter(&"effects_scale", _effects_scale)
	# 0 drops grain too
	screen_rect.visible = _effects_scale > 0.0


func _use_cheapest_screen_material() -> void:
	var strength: float = _material.get_shader_parameter(&"strength")
	screen_rect.material = _material if strength > 0.0 else _grain_material


# camera offsets ∵ addon owns transform + only writes offsets while blending between cameras
func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return
	var strength: float = _material.get_shader_parameter(&"strength") * _effects_scale
	# before offsets ∵ resource change makes addon write all camera fields
	_scale_active_pcam_fov(camera, lerpf(1.0, fov_scale, strength) * extra_fov_scale)
	var reach: float = profile.shake_distance * strength + extra_shake_distance
	var time: float = Time.get_ticks_msec() / 1000.0 * profile.shake_speed
	# two speeds that never line up ∴ sway doesnt visibly repeat
	camera.h_offset = sin(time) * reach
	camera.v_offset = sin(time * 1.3) * reach
	# sleeps once offsets + fov are back, zone change wakes it
	var has_extras: bool = extra_shake_distance > 0.0 or extra_fov_scale != 1.0
	set_process(strength > 0.0 or has_extras or (_tween != null and _tween.is_running()))


# through pcam ∵ addon writes camera fov on switch + blends to live pcam fov
func _scale_active_pcam_fov(camera: Camera3D, fov_multiplier: float) -> void:
	var pcam: PhantomCamera3D = _get_active_pcam(camera)
	if not pcam:
		return
	if not pcam in _base_fov_per_pcam:
		_base_fov_per_pcam[pcam] = camera.fov
		if pcam.camera_3d_resource:
			# scene resource is shared by every instance
			pcam.camera_3d_resource = pcam.camera_3d_resource.duplicate()
			_base_fov_per_pcam[pcam] = pcam.get_fov()
		else:
			Log.error("%s: %s has no Camera3DResource, sanity fov does nothing there" % [name, pcam.name])
	if pcam.camera_3d_resource:
		if pcam in _written_fov_per_pcam and not is_equal_approx(pcam.get_fov(), _written_fov_per_pcam[pcam]):
			_base_fov_per_pcam[pcam] = pcam.get_fov()
		_written_fov_per_pcam[pcam] = _base_fov_per_pcam[pcam] * fov_multiplier
		pcam.set_fov(_written_fov_per_pcam[pcam])


# null when camera has no PhantomCameraHost
func _get_active_pcam(camera: Camera3D) -> PhantomCamera3D:
	for host: PhantomCameraHost in PhantomCameraManager.get_phantom_camera_hosts():
		if host.camera_3d == camera:
			return host.get_active_pcam() as PhantomCamera3D
	return null


func _on_sanity_zone_changed(zone: int) -> void:
	if _tween:
		_tween.kill()
	screen_rect.material = _material
	_tween = create_tween()
	_tween.tween_property(
		_material,
		"shader_parameter/strength",
		profile.strength_per_zone[zone],
		profile.fade_time,
	)
	_tween.tween_callback(_use_cheapest_screen_material)
	set_process(true)
