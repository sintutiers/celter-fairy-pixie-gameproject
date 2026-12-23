# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Video option decides ambient occlusion, not what level scene has.
extends GutTest

var _environment: Environment


#region Setup/Teardown
func before_each() -> void:
	_environment = Environment.new()
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = _environment
	add_child_autofree(world_environment)


func after_each() -> void:
	_set_ambient_occlusion(true)
#endregion


#region Tests
func test_option_off_wins_over_level() -> void:
	_environment.ssao_enabled = true
	_set_ambient_occlusion(false)
	add_child_autofree(AmbientOcclusionOption.new())
	assert_false(_environment.ssao_enabled)


func test_change_in_pause_menu_shows_after_unpause() -> void:
	_set_ambient_occlusion(false)
	var option: AmbientOcclusionOption = AmbientOcclusionOption.new()
	add_child_autofree(option)
	_set_ambient_occlusion(true)
	option.notification(Node.NOTIFICATION_UNPAUSED)
	assert_true(_environment.ssao_enabled)
#endregion


#region Helpers
# in-memory config from pre_run_hook.gd, set_config would write player options to disk
func _set_ambient_occlusion(is_on: bool) -> void:
	PlayerConfig.config_file.set_value(AppSettings.VIDEO_SECTION, GameSettings.AMBIENT_OCCLUSION_KEY, is_on)
#endregion
