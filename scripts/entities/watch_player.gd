# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Turns parent (head) to face player, front = +Z. Ignores body ∴ head turns full circle when body turns away.
## @experimental: Prototype for FDD questions, see showcase 19_Npc.
class_name WatchPlayer
extends ThingBehavior


func _process(_delta: float) -> void:
	face_horizontally(_parent, _player.global_position)
