# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sound answer (GDD Presentation, sanity changes audio): lower sanity zone muffles all sound
## (low pass on Master), detunes music (pitch shift on Music bus) + plays [member whispers] from
## random spot near player at/below [member whisper_zone]. 1 warped theme, not 1 /zone.
## W/ Subtitles option on, [member subtitle] says where each whisper came from (GDD: subtitles for important sounds).
## Low pass + pitch shift sit off in default_bus_layout.tres, on only while this is in tree.
## Works alone, finds player itself.
## @experimental: Prototype for FDD questions, in showcase 18_Seeing.
class_name SanityAudio
extends Node

const MASTER_BUS: StringName = &"Master"
const MUSIC_BUS: StringName = &"Music"

## Low pass cutoff in Hz /[member SanityComponent.zone], 0 = lowest. 20500 = open.
@export var cutoff_per_zone: PackedFloat32Array = PackedFloat32Array([500.0, 1200.0, 4000.0, 20500.0])
## Music pitch /zone. < 1 = lower + slower sounding.
@export var pitch_per_zone: PackedFloat32Array = PackedFloat32Array([0.9, 0.95, 0.98, 1.0])
## Seconds to fade between zones.
@export var fade_time: float = 1.5
## Wrong sounds, played at random spots near player.
@export var whispers: Array[AudioStream]
## Highest zone whispers play in.
@export var whisper_zone: int = 1
## Seconds between whispers.
@export var whisper_interval: float = 5.0
## Whisper distance from player in metres.
@export var whisper_distance: float = 4.0
## Caption for whispers, hidden between them. ∅ = no captions.
@export var subtitle: Label
## Seconds caption stays.
@export var subtitle_time: float = 2.5

var _api: PlayerApi
var _player: Node3D
var _low_pass: AudioEffectLowPassFilter
var _pitch_shift: AudioEffectPitchShift
var _whisper_player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _tween: Tween


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _player or not _api.sanity:
		Log.error("%s: needs 3D player w/ SanityComponent" % name)
		return
	# both checked ∴ both errors show
	var has_cutoffs: bool = _api.sanity.has_one_value_per_zone(cutoff_per_zone.size(), self, "cutoff_per_zone")
	var has_pitches: bool = _api.sanity.has_one_value_per_zone(pitch_per_zone.size(), self, "pitch_per_zone")
	if not has_cutoffs or not has_pitches:
		return
	_low_pass = _enable_bus_effect(MASTER_BUS, AudioEffectLowPassFilter) as AudioEffectLowPassFilter
	_pitch_shift = _enable_bus_effect(MUSIC_BUS, AudioEffectPitchShift) as AudioEffectPitchShift
	if not _low_pass or not _pitch_shift:
		return
	_low_pass.cutoff_hz = cutoff_per_zone[_api.sanity.zone]
	_pitch_shift.pitch_scale = pitch_per_zone[_api.sanity.zone]
	_api.sanity.zone_changed.connect(_on_sanity_zone_changed)
	_whisper_player.bus = MASTER_BUS
	add_child(_whisper_player)
	var timer: Timer = Timer.new()
	timer.wait_time = whisper_interval
	timer.autostart = true
	timer.timeout.connect(_play_whisper)
	add_child(timer)


# bus effects outlive scenes ∴ off here, else menu stays muffled
func _exit_tree() -> void:
	_disable_bus_effect(MASTER_BUS, _low_pass)
	_disable_bus_effect(MUSIC_BUS, _pitch_shift)


func _on_sanity_zone_changed(zone: int) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_low_pass, "cutoff_hz", cutoff_per_zone[zone], fade_time)
	_tween.tween_property(_pitch_shift, "pitch_scale", pitch_per_zone[zone], fade_time)


func _play_whisper() -> void:
	if whispers.is_empty() or _api.sanity.zone > whisper_zone:
		return
	var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_whisper_player.global_position = _player.global_position + direction * whisper_distance
	_whisper_player.stream = whispers.pick_random()
	_whisper_player.play()
	GameLog.write(&"audio", "play", _whisper_player.stream.resource_path.get_file(), "from", _get_direction_name(direction))
	if subtitle and GameSettings.has_subtitles():
		subtitle.text = "[whispering, %s]" % _get_direction_name(direction)
		subtitle.show()
		get_tree().create_timer(subtitle_time).timeout.connect(subtitle.hide)


# relative to camera, not player: camera is what screen + ears follow
func _get_direction_name(offset: Vector3) -> String:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return "near you"
	var side: float = offset.dot(camera.global_basis.x)
	var front: float = offset.dot(-camera.global_basis.z)
	if absf(side) > absf(front):
		return "right" if side > 0.0 else "left"
	return "ahead" if front > 0.0 else "behind you"


# first effect of [param type] on [param bus], turned on/null + error
func _enable_bus_effect(bus: StringName, type: Variant) -> AudioEffect:
	var bus_index: int = AudioServer.get_bus_index(bus)
	for effect_index: int in AudioServer.get_bus_effect_count(bus_index) if bus_index != -1 else 0:
		var effect: AudioEffect = AudioServer.get_bus_effect(bus_index, effect_index)
		if is_instance_of(effect, type):
			AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
			return effect
	Log.error("%s: audio bus %s needs %s in default_bus_layout.tres" % [name, bus, type])
	return null


func _disable_bus_effect(bus: StringName, effect: AudioEffect) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus)
	for effect_index: int in AudioServer.get_bus_effect_count(bus_index) if bus_index != -1 else 0:
		if AudioServer.get_bus_effect(bus_index, effect_index) == effect:
			AudioServer.set_bus_effect_enabled(bus_index, effect_index, false)
			return
