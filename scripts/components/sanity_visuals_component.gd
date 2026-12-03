# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows sanity loss on screen: tints, tilts, splits colors, darkens + warps view /sanity zone
## + shakes 3D camera + narrows its view. Grain + light vignette stay on at full sanity, see shader.
## All of it scaled by Sanity Effects option, 0 = off, see [method GameSettings.get_sanity_effects_scale].
## View narrows through [method PhantomCamera3D.set_fov] of active pcam ∴ addon blends it on camera
## switch. Every pcam needs [Camera3DResource], w/o one fov stays + error.
## Listens to [signal SanityComponent.zone_changed] ∴ meter knows ∅ about visuals.
## Sound + enemy reactions belong in their own listeners, not here.
## @experimental: Placeholder look until art direction is decided.
class_name SanityVisualsComponent
extends Component

## Full screen rect w/ ShaderMaterial of sanity_visuals.gdshader, in ScreenEffects (CanvasLayer 0)
## of player scene: over world, under HUD (layer 1) + dialogue balloon (layer 100).
@export var screen_rect: ColorRect
const DEFAULT_PROFILE_ID: String = "base:sanity_visuals"
## Numbers, shared by everything w/ same profile. ∅ = DEFAULT_PROFILE_ID.
@export var profile: SanityVisualsProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile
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

# fov of own resource copy before scaling, also holds pcams w/o resource ∴ they error once
var _base_fov_per_pcam: Dictionary[PhantomCamera3D, float] = { }
# last fov this wrote /pcam, other value there = [PlayerCameraTuning]/patch wrote new base
var _written_fov_per_pcam: Dictionary[PhantomCamera3D, float] = { }

var _material: ShaderMaterial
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
	_material.set_shader_parameter(&"strength", profile.strength_per_zone[sanity_component.zone] * _effects_scale)
	sanity_component.zone_changed.connect(_on_sanity_zone_changed)


# options only change in pause menu ∴ read again on unpause
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and sanity_component:
		_read_sanity_effects_scale()
		_on_sanity_zone_changed(sanity_component.zone)


func _read_sanity_effects_scale() -> void:
	_effects_scale = GameSettings.get_sanity_effects_scale()
	# 0 also drops grain + base vignette, not only zone strength
	screen_rect.visible = _effects_scale > 0.0


# through camera offsets, not transform: camera addon owns transform
# + only writes offsets while blending between cameras
func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return
	var strength: float = _material.get_shader_parameter(&"strength")
	# before offsets: resource change makes addon write all camera fields, offsets included
	_scale_active_pcam_fov(camera, lerpf(1.0, fov_scale, strength) * extra_fov_scale)
	var reach: float = profile.shake_distance * strength + extra_shake_distance
	var time: float = Time.get_ticks_msec() / 1000.0 * profile.shake_speed
	# two speeds that never line up ∴ sway doesnt visibly repeat
	camera.h_offset = sin(time) * reach
	camera.v_offset = sin(time * 1.3) * reach
	# sleeps at full sanity once offsets + fov are back, zone change wakes it
	var has_extras: bool = extra_shake_distance > 0.0 or extra_fov_scale != 1.0
	set_process(strength > 0.0 or has_extras or (_tween != null and _tween.is_running()))


# through pcam, not camera: addon writes camera fov on switch + blends to live pcam fov
func _scale_active_pcam_fov(camera: Camera3D, fov_multiplier: float) -> void:
	var pcam: PhantomCamera3D = _get_active_pcam(camera)
	if not pcam:
		return
	if not pcam in _base_fov_per_pcam:
		_base_fov_per_pcam[pcam] = camera.fov
		if pcam.camera_3d_resource:
			# own copy: fov changes at runtime + resource can be shared by every instance
			pcam.camera_3d_resource = pcam.camera_3d_resource.duplicate()
			_base_fov_per_pcam[pcam] = pcam.get_fov()
		else:
			Log.error("%s: %s has no Camera3DResource, sanity fov does nothing there" % [name, pcam.name])
	if pcam.camera_3d_resource:
		if pcam in _written_fov_per_pcam and not is_equal_approx(pcam.get_fov(), _written_fov_per_pcam[pcam]):
			_base_fov_per_pcam[pcam] = pcam.get_fov()
		_written_fov_per_pcam[pcam] = _base_fov_per_pcam[pcam] * fov_multiplier
		pcam.set_fov(_written_fov_per_pcam[pcam])


# ∅ when camera has no PhantomCameraHost
func _get_active_pcam(camera: Camera3D) -> PhantomCamera3D:
	for host: PhantomCameraHost in PhantomCameraManager.get_phantom_camera_hosts():
		if host.camera_3d == camera:
			return host.get_active_pcam() as PhantomCamera3D
	return null


func _on_sanity_zone_changed(zone: int) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(
		_material,
		"shader_parameter/strength",
		profile.strength_per_zone[zone] * _effects_scale,
		profile.fade_time,
	)
	set_process(true)
