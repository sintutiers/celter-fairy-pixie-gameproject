# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Our options from options menu: accessibility (Game tab, GDD accessibility questions) + UI size (Video tab).
## Template option controls write them to [PlayerConfig] under [constant AppSettings.GAME_SECTION]/
## [constant AppSettings.VIDEO_SECTION], key = option name in pascal case ∴ keys here must match option names in scenes.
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
## Video option "UI Scale Auto": UI scale follows window size, see [code]UiScale[/code].
const UI_SCALE_AUTO_KEY: StringName = &"UIScaleAuto"
## Video option "UI Scale": UI scale while auto is off, 1 = 100%.
const UI_SCALE_KEY: StringName = &"UIScale"
## Video options "Menu/Dialogue/HUD Text Size": multiply font sizes of their area, 1 = 100%,
## see [code]UIScale[/code].
const MENU_TEXT_SCALE_KEY: StringName = &"MenuTextScale"
const DIALOGUE_TEXT_SCALE_KEY: StringName = &"DialogueTextScale"
const HUD_TEXT_SCALE_KEY: StringName = &"HudTextScale"
const TEXT_SCALE_KEYS: Array[StringName] = [MENU_TEXT_SCALE_KEY, DIALOGUE_TEXT_SCALE_KEY, HUD_TEXT_SCALE_KEY]


## SANITY_EFFECTS_KEY, 1 when never set.
static func get_sanity_effects_scale() -> float:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_EFFECTS_KEY, 1.0)


## SANITY_DRAIN_KEY, 1 when never set.
static func get_sanity_drain_scale() -> float:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_DRAIN_KEY, 1.0)


## CAMERA_SHAKE_KEY, 1 when never set.
static func get_camera_shake_scale() -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, CAMERA_SHAKE_KEY, 1.0)


## UI_SCALE_AUTO_KEY, on when never set.
static func is_ui_scale_auto() -> bool:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, UI_SCALE_AUTO_KEY, true)


## UI_SCALE_KEY, 1 when never set.
static func get_ui_scale() -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, UI_SCALE_KEY, 1.0)


## Text size of area_key (one of TEXT_SCALE_KEYS), 1 when never set.
static func get_text_scale(area_key: StringName) -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, area_key, 1.0)


## SANITY_BAR_KEY, always when never set.
static func get_sanity_bar_shown_when() -> SanityMeter.ShownWhen:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_BAR_KEY, SanityMeter.ShownWhen.ALWAYS)


## AUTO_EXPLANATIONS_KEY, on when never set.
static func has_auto_explanations() -> bool:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, AUTO_EXPLANATIONS_KEY, true)


## SUBTITLES_KEY, on when never set.
static func has_subtitles() -> bool:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SUBTITLES_KEY, true)
