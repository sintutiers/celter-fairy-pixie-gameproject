# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Turns ambient occlusion of level environment on/off w/ video option. Wins over ssao_enabled in level,
## which only shows it in editor. Does ∅ in level w/o environment (2D).
class_name AmbientOcclusionOption
extends Node


# WorldEnvironment sets world on enter tree ∴ already there
func _ready() -> void:
	_apply_option()


# options only change in pause menu
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_apply_option()


func _apply_option() -> void:
	var environment: Environment = get_viewport().find_world_3d().environment
	if environment:
		environment.ssao_enabled = GameSettings.has_ambient_occlusion()
