# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Accessibility options from Game tab of options menu (GDD accessibility questions).
## Template option controls write them to [PlayerConfig] under [constant AppSettings.GAME_SECTION],
## key = option name in pascal case ∴ keys here must match option names in game_options_menu.tscn.
## Not saved game state: belongs to player, not save.
class_name GameSettings
extends RefCounted

## Option "Sanity Effects": 0 to 1, scales screen distortion, shake + fov change. 0 = off.
const SANITY_EFFECTS_KEY: StringName = &"SanityEffects"
## Option "Sanity Drain": 0 to 1, scales flat drain /second (easy mode). 0 = only events drain.
const SANITY_DRAIN_KEY: StringName = &"SanityDrain"
## Option "Subtitles": captions for important sounds.
const SUBTITLES_KEY: StringName = &"Subtitles"
## Option "Auto Explanations": explanation popup opens by itself on walk in, see [ExplanationPanel].
const AUTO_EXPLANATIONS_KEY: StringName = &"AutoExplanations"
## Option "Sanity Bar": when HUD sanity bar shows, [enum SanityMeter.ShownWhen] as int.
const SANITY_BAR_KEY: StringName = &"SanityBar"
## Video option "Camera Shake": 0 to 1, scales threat camera effects + rumble, under
## [constant AppSettings.VIDEO_SECTION] ∵ template put it in video tab.
const CAMERA_SHAKE_KEY: StringName = &"CameraShake"


## [constant SANITY_EFFECTS_KEY], 1 when never set.
static func get_sanity_effects_scale() -> float:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_EFFECTS_KEY, 1.0)


## [constant SANITY_DRAIN_KEY], 1 when never set.
static func get_sanity_drain_scale() -> float:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_DRAIN_KEY, 1.0)


## [constant CAMERA_SHAKE_KEY], 1 when never set.
static func get_camera_shake_scale() -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, CAMERA_SHAKE_KEY, 1.0)


## [constant SANITY_BAR_KEY], always when never set.
static func get_sanity_bar_shown_when() -> SanityMeter.ShownWhen:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_BAR_KEY, SanityMeter.ShownWhen.ALWAYS)


## [constant AUTO_EXPLANATIONS_KEY], on when never set.
static func has_auto_explanations() -> bool:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, AUTO_EXPLANATIONS_KEY, true)


## [constant SUBTITLES_KEY], on when never set.
static func has_subtitles() -> bool:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SUBTITLES_KEY, true)
