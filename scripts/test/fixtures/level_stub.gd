# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Stands in for level.gd as owner: remembers level change instead of doing it.
extends Node3D

var changed_to_paths: Array[String] = []


func change_level_to(level_path: String) -> void:
	changed_to_paths.append(level_path)
