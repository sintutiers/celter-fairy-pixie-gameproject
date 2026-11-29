# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Plays [member profile]: effects that grow w/ nearness of closest enemy (nodes in
## [member ThreatFeedbackProfile.enemy_group]) + effects on sanity hits ([signal SanityComponent.damaged]).
## Vignette + flash on own screen layer, camera through [member SanityVisualsComponent.extra_shake_distance]
## + [member SanityVisualsComponent.extra_fov_scale] ∴ camera has 1 writer. Heartbeat + hit sound own players.
## Sanity Effects option scales screen, Camera Shake option scales camera + rumble, see [GameSettings].
## Sanity meter jolt is drawn by [SanityMeter], it reads [member profile] from here.
## Dependencies (sanity_component, sanity_visuals, body) are injected by body.
## @experimental: Placeholder look + sound until art direction is decided.
class_name ThreatFeedbackComponent
extends Component

const SHADER: Shader = preload("res://scripts/components/threat_feedback.gdshader")
## Default of [member ThreatFeedbackProfile.enemy_group], enemies join it themselves.
const ENEMY_GROUP_DEFAULT: StringName = &"enemies"

## Every effect + its numbers, see [ThreatFeedbackProfile].
@export var profile: ThreatFeedbackProfile

var sanity_component: SanityComponent
## Optional: ∅ = camera effects do ∅.
var sanity_visuals: SanityVisualsComponent
var body: Node3D

# smoothed 0-1
var _nearness: float = 0.0
# 0-1 through current heartbeat
var _beat_phase: float = 0.0
# tweened by damage, 0 at rest
var _flash: float = 0.0
var _damage_shake: float = 0.0
# killed on next hit ∴ 2 fades never fight over same value
var _flash_tween: Tween
var _damage_shake_tween: Tween
var _effects_scale: float = 1.0
var _camera_scale: float = 1.0
var _material: ShaderMaterial = ShaderMaterial.new()
var _heartbeat_player: AudioStreamPlayer = AudioStreamPlayer.new()
var _hit_player: AudioStreamPlayer = AudioStreamPlayer.new()


func _on_ready() -> void:
	_material.shader = SHADER
	var rect: ColorRect = ColorRect.new()
	rect.material = _material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer: CanvasLayer = CanvasLayer.new()
	# over world + sanity visuals (also 0, added earlier), under HUD (layer 1)
	layer.layer = 0
	layer.add_child(rect)
	add_child(layer)
	add_child(_heartbeat_player)
	add_child(_hit_player)


func _on_setup() -> void:
	if not _require_dependencies({ "profile": profile, "sanity_component": sanity_component, "body": body }):
		set_physics_process(false)
		return
	_heartbeat_player.stream = profile.heartbeat_sound
	if profile.heartbeat_enabled and not profile.heartbeat_sound:
		Log.error("%s: heartbeat_enabled but profile has no heartbeat_sound" % name)
	_heartbeat_player.bus = _get_existing_bus(profile.heartbeat_bus)
	_hit_player.stream = profile.hit_sound
	_hit_player.bus = _get_existing_bus(profile.hit_sound_bus)
	if profile.hit_sound_enabled and not profile.hit_sound:
		Log.error("%s: hit_sound_enabled but profile has no hit_sound" % name)
	_material.set_shader_parameter(&"vignette_color", profile.vignette_color)
	_material.set_shader_parameter(&"flash_color", profile.flash_color)
	_read_option_scales()
	sanity_component.damaged.connect(_on_sanity_damaged)


# options only change in pause menu ∴ read again on unpause
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and profile:
		_read_option_scales()


func _physics_process(delta: float) -> void:
	var target: float = profile.get_nearness(_find_nearest_enemy_distance())
	_nearness = lerpf(_nearness, target, 1.0 - exp(-delta / maxf(profile.nearness_smoothing, 0.001)))
	_beat_phase += delta * lerpf(profile.heartbeat_bpm.x, profile.heartbeat_bpm.y, _nearness) / 60.0
	if _beat_phase >= 1.0:
		_beat_phase -= 1.0
		_on_heartbeat()
	_update_screen()
	_update_camera()



func _read_option_scales() -> void:
	_effects_scale = GameSettings.get_sanity_effects_scale()
	_camera_scale = GameSettings.get_camera_shake_scale()


func _get_existing_bus(bus: StringName) -> StringName:
	if AudioServer.get_bus_index(bus) == -1:
		Log.error("%s: no audio bus '%s', plays on Master" % [name, bus])
		return &"Master"
	return bus


# INF = ∅ enemy
func _find_nearest_enemy_distance() -> float:
	var nearest: float = INF
	for enemy: Node in get_tree().get_nodes_in_group(profile.enemy_group):
		var enemy_3d: Node3D = enemy as Node3D
		if enemy_3d:
			nearest = minf(nearest, body.global_position.distance_to(enemy_3d.global_position))
	return nearest


func _on_heartbeat() -> void:
	if _nearness < 0.01:
		return
	if profile.heartbeat_enabled and profile.heartbeat_sound:
		_heartbeat_player.volume_db = lerpf(profile.heartbeat_volume_db.x, profile.heartbeat_volume_db.y, _nearness)
		_heartbeat_player.play()
		GameLog.write(&"audio", "play", _heartbeat_player.stream.resource_path.get_file(), "%.1f dB" % _heartbeat_player.volume_db)
	if profile.rumble_enabled and _camera_scale > 0.0:
		var strength: Vector2 = profile.rumble_strength * _nearness * _camera_scale
		# output only, not input reading, see test_code_conventions
		Input.start_joy_vibration(0, strength.x, strength.y, profile.rumble_time)


func _update_screen() -> void:
	var vignette: float = 0.0
	if profile.vignette_enabled:
		# sharp at beat, fades till next one
		var pulse: float = exp(-_beat_phase * 6.0)
		vignette = profile.vignette_strength * _nearness * (1.0 - profile.vignette_pulse + profile.vignette_pulse * pulse)
	_material.set_shader_parameter(&"vignette", vignette * _effects_scale)
	_material.set_shader_parameter(&"flash", _flash * _effects_scale)


func _update_camera() -> void:
	if not sanity_visuals:
		return
	var shake: float = _damage_shake
	var fov_scale: float = 1.0
	if profile.camera_unease_enabled:
		shake += profile.camera_unease_shake * _nearness
		fov_scale = lerpf(1.0, profile.camera_unease_fov_scale, _nearness)
	sanity_visuals.extra_shake_distance = shake * _camera_scale
	sanity_visuals.extra_fov_scale = lerpf(1.0, fov_scale, _camera_scale)


func _on_sanity_damaged(amount: float) -> void:
	var strength: float = profile.get_damage_strength(amount)
	if profile.flash_enabled:
		if _flash_tween:
			_flash_tween.kill()
		_flash = profile.flash_strength * strength
		_flash_tween = create_tween()
		_flash_tween.tween_property(self, ^"_flash", 0.0, profile.flash_time)
	if profile.damage_shake_enabled:
		if _damage_shake_tween:
			_damage_shake_tween.kill()
		_damage_shake = profile.damage_shake_distance * strength
		_damage_shake_tween = create_tween()
		_damage_shake_tween.tween_property(self, ^"_damage_shake", 0.0, profile.damage_shake_time)
	if profile.hit_sound_enabled and profile.hit_sound:
		_hit_player.play()
		GameLog.write(&"audio", "play", _hit_player.stream.resource_path.get_file())
