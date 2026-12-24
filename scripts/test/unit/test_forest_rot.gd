# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ForestRot] follows feed_tree: stage 1 = healthy, 4 = rotten.
extends GameIsolatedTest

const QUEST_ID: String = "feed_tree"
const HEALTHY_FOG_DEPTH_END: float = 65.0

var _level_environment: Environment


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
#endregion


#region Tests
func test_healthy_until_first_root() -> void:
	_set_stage(1)
	var rot: ForestRot = _add_forest_rot()
	assert_almost_eq(rot.world_environment.environment.fog_depth_end, HEALTHY_FOG_DEPTH_END, 0.001)
	assert_almost_eq(rot.music.pitch_scale, 1.0, 0.001)
	assert_eq(_get_playing(rot), [true, true, true])


func test_stays_rotten_on_load() -> void:
	_set_stage(4)
	var rot: ForestRot = _add_forest_rot()
	assert_almost_eq(rot.world_environment.environment.fog_depth_end, rot.rotten_fog_depth_end, 0.001)
	assert_almost_eq(rot.sun.light_energy, rot.rotten_sun_energy, 0.001)
	assert_almost_eq(rot.music.pitch_scale, rot.rotten_music_pitch, 0.001)
	assert_eq(_get_playing(rot), [false, false, false])
	assert_almost_eq(_level_environment.fog_depth_end, HEALTHY_FOG_DEPTH_END, 0.001, "scene resource stays healthy")


func test_each_root_makes_it_worse() -> void:
	_set_stage(1)
	var rot: ForestRot = _add_forest_rot()
	_set_stage(2)
	await wait_seconds(rot.climb_time * 2.0)
	var expected: float = lerpf(HEALTHY_FOG_DEPTH_END, rot.rotten_fog_depth_end, 1.0 / rot.tasks)
	assert_almost_eq(rot.world_environment.environment.fog_depth_end, expected, 0.001)
	assert_eq(_get_playing(rot), [false, true, true])


func test_music_comes_back_after_silence() -> void:
	_set_stage(3)
	var rot: ForestRot = _add_forest_rot()
	_set_stage(4)
	await wait_seconds(0.2)
	assert_almost_eq(rot.music.volume_db, ForestRot.SILENT_VOLUME_DB, 0.001)
	# gate moves quest on, thats not another root
	_set_stage(5)
	await wait_seconds(rot.silence_seconds)
	assert_almost_eq(rot.music.volume_db, 0.0, 0.001)
#endregion


#region Helpers
func _set_stage(stage: int) -> void:
	GameState.set_fact(QuestData.get_stage_fact_key(QUEST_ID), stage)


func _get_playing(rot: ForestRot) -> Array:
	return rot.ambience.map(func(player: AudioStreamPlayer) -> bool: return player.playing)


func _add_forest_rot() -> ForestRot:
	_level_environment = Environment.new()
	_level_environment.fog_depth_end = HEALTHY_FOG_DEPTH_END
	var rot: ForestRot = ForestRot.new()
	rot.climb_time = 0.05
	rot.silence_seconds = 0.5
	rot.world_environment = WorldEnvironment.new()
	rot.world_environment.environment = _level_environment
	rot.add_child(rot.world_environment)
	rot.sun = DirectionalLight3D.new()
	rot.add_child(rot.sun)
	rot.music = AudioStreamPlayer.new()
	rot.add_child(rot.music)
	for _index: int in rot.tasks:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = AudioStreamGenerator.new()
		player.autoplay = true
		rot.add_child(player)
		rot.ambience.append(player)
	add_child_autofree(rot)
	return rot
#endregion
