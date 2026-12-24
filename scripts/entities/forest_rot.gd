# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Forest gets worse w/ stage of quest_id: mist closer, sun colder, music slower. Same stages as [TreeRot].
## Each task also takes 1 sound of ambience away. After last one everything is silent for a while, then only music comes back.
## Follows quest, not sanity ∴ every player sees it. Look set in level = healthy.
class_name ForestRot
extends Node

const SILENT_VOLUME_DB: float = -60.0

@export var quest_id: String = "feed_tree"
## Earlier stages = healthy.
@export var first_task_stage: int = 1
@export var tasks: int = 3
## Seconds /task.
@export var climb_time: float = 3.0
## Needs depth fog.
@export var world_environment: WorldEnvironment
@export var sun: DirectionalLight3D
## Its mist fades from what this sets. ∅ = level w/o border.
@export var border: LevelBorder
## Slows down, bus is left to [SanityAudio].
@export var music: AudioStreamPlayer
## Must loop + autoplay. First one is gone after first task, 1 /task.
@export var ambience: Array[AudioStreamPlayer] = []
## Once dead, w/o music too.
@export var silence_seconds: float = 12.0
@export_group("Rotten")
## ⚠ Above [member LevelBorder.mist_view_distance], else border mist opens view up.
@export var rotten_fog_depth_end: float = 32.0
@export var rotten_fog_color: Color = Color(0.09, 0.13, 0.15)
@export var rotten_sun_color: Color = Color(0.5, 0.62, 0.85)
@export var rotten_sun_energy: float = 0.2
@export var rotten_music_pitch: float = 0.7

var _tasks_done: int = 0
var _rot: float = 0.0
var _healthy_fog_depth_end: float
var _healthy_fog_color: Color
var _healthy_sun_color: Color
var _healthy_sun_energy: float
var _healthy_music_pitch: float
var _tween: Tween


func _ready() -> void:
	if not world_environment or not world_environment.environment or not sun or not music:
		Log.error("%s: needs world_environment w/ environment, sun + music" % name)
		return
	# own copy: scene resource is kept for next load of level
	world_environment.environment = world_environment.environment.duplicate() as Environment
	_healthy_fog_depth_end = world_environment.environment.fog_depth_end
	_healthy_fog_color = world_environment.environment.fog_light_color
	_healthy_sun_color = sun.light_color
	_healthy_sun_energy = sun.light_energy
	_healthy_music_pitch = music.pitch_scale
	_tasks_done = _get_tasks_done()
	_set_rot(float(_tasks_done) / tasks)
	for index: int in mini(_tasks_done, ambience.size()):
		ambience[index].stop()
	GameState.events.fact_changed.connect(_on_fact_changed)


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key != QuestData.get_stage_fact_key(quest_id) or _get_tasks_done() == _tasks_done:
		return
	_tasks_done = _get_tasks_done()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_rot, _rot, float(_tasks_done) / tasks, climb_time)
	for index: int in mini(_tasks_done, ambience.size()):
		_fade_out_for_good(ambience[index])
	if _tasks_done == tasks:
		_silence_music()


func _get_tasks_done() -> int:
	return clampi(QuestData.get_saved_stage(quest_id) - first_task_stage, 0, tasks)


func _fade_out_for_good(player: AudioStreamPlayer) -> void:
	if not player.playing:
		return
	var tween: Tween = player.create_tween()
	tween.tween_property(player, ^"volume_db", SILENT_VOLUME_DB, climb_time)
	tween.tween_callback(player.stop)


func _silence_music() -> void:
	var volume_db: float = music.volume_db
	var tween: Tween = music.create_tween()
	tween.tween_property(music, ^"volume_db", SILENT_VOLUME_DB, climb_time)
	tween.tween_interval(silence_seconds)
	tween.tween_property(music, ^"volume_db", volume_db, climb_time)


func _set_rot(rot: float) -> void:
	_rot = rot
	# read each time ∵ LevelBorder swaps in its own copy on load
	var environment: Environment = world_environment.environment
	environment.fog_depth_end = lerpf(_healthy_fog_depth_end, rotten_fog_depth_end, rot)
	if border:
		border.open_fog_depth_end = environment.fog_depth_end
	environment.fog_light_color = _healthy_fog_color.lerp(rotten_fog_color, rot)
	sun.light_color = _healthy_sun_color.lerp(rotten_sun_color, rot)
	sun.light_energy = lerpf(_healthy_sun_energy, rotten_sun_energy, rot)
	music.pitch_scale = lerpf(_healthy_music_pitch, rotten_music_pitch, rot)
