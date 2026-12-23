# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Our options from options menu. Template option controls write them to [PlayerConfig],
## key = option name in pascal case ∴ keys here must match option names in scenes.
class_name GameSettings
extends RefCounted

## 0 to 1, scales screen distortion, shake + fov change.
const SANITY_EFFECTS_KEY: StringName = &"SanityEffects"
## 0 to 1, scales flat drain /second (easy mode). 0 = only events drain.
const SANITY_DRAIN_KEY: StringName = &"SanityDrain"
## Captions for important sounds.
const SUBTITLES_KEY: StringName = &"Subtitles"
## Explanation popup opens by itself on walk in, see [ExplanationPanel].
const AUTO_EXPLANATIONS_KEY: StringName = &"AutoExplanations"
## [enum SanityMeter.ShownWhen] as int.
const SANITY_BAR_KEY: StringName = &"SanityBar"
## 0 to 1, scales threat camera effects + rumble. In [constant AppSettings.VIDEO_SECTION] ∵ template put it in video tab.
const CAMERA_SHAKE_KEY: StringName = &"CameraShake"
## Darkens corners. Full screen effect ∴ off = faster.
const AMBIENT_OCCLUSION_KEY: StringName = &"AmbientOcclusion"
## Follows window size, see [code]UIScale[/code].
const UI_SCALE_AUTO_KEY: StringName = &"UIScaleAuto"
## Used while auto is off, 1 = 100%.
const UI_SCALE_KEY: StringName = &"UIScale"
## Multiply font sizes of their area, 1 = 100%.
const MENU_TEXT_SCALE_KEY: StringName = &"MenuTextScale"
const DIALOGUE_TEXT_SCALE_KEY: StringName = &"DialogueTextScale"
const HUD_TEXT_SCALE_KEY: StringName = &"HudTextScale"
const TEXT_SCALE_KEYS: Array[StringName] = [MENU_TEXT_SCALE_KEY, DIALOGUE_TEXT_SCALE_KEY, HUD_TEXT_SCALE_KEY]


static func get_sanity_effects_scale() -> float:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_EFFECTS_KEY, 1.0)


static func get_sanity_drain_scale() -> float:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_DRAIN_KEY, 1.0)


static func get_camera_shake_scale() -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, CAMERA_SHAKE_KEY, 1.0)


static func has_ambient_occlusion() -> bool:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, AMBIENT_OCCLUSION_KEY, true)


static func is_ui_scale_auto() -> bool:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, UI_SCALE_AUTO_KEY, true)


static func get_ui_scale() -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, UI_SCALE_KEY, 1.0)


## area_key = one of TEXT_SCALE_KEYS.
static func get_text_scale(area_key: StringName) -> float:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, area_key, 1.0)


static func get_sanity_bar_shown_when() -> SanityMeter.ShownWhen:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SANITY_BAR_KEY, SanityMeter.ShownWhen.ALWAYS)


static func has_auto_explanations() -> bool:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, AUTO_EXPLANATIONS_KEY, true)


static func has_subtitles() -> bool:
	return PlayerConfig.get_config(AppSettings.GAME_SECTION, SUBTITLES_KEY, true)
