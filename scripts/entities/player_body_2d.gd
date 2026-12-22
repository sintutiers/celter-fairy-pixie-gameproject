# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## 2D twin of [PlayerBody]. No interaction yet, [InteractionComponent] is 3D only.
class_name PlayerBody2D
extends CharacterBody2D

@export var movement_profile: MovementProfile

## Set when body enters tree.
var api: PlayerApi


func _enter_tree() -> void:
	# runs again when body is moved in tree
	if api:
		return
	api = PlayerBody.wire_player_components(self, movement_profile)
