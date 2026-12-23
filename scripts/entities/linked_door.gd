# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Door to other spot in same level, other way back = 2nd door. Can be locked, talk, ETC like any [InteractableThing].
class_name LinkedDoor
extends InteractableThing

@export_group("Linked Door")
## Feet land on it.
@export var target: Node3D
## Instead of target from low_sanity_stage on. ∅ = always target.
@export var low_sanity_target: Node3D
## See [method PlayerApi.get_sanity_stage], 3 = lowest.
@export_range(1, 3) var low_sanity_stage: int = 3
## Seconds, out + in.
@export var fade_seconds: float = 0.25


func _ready() -> void:
	super()
	if not target:
		Log.error("%s: needs target, door leads nowhere" % name)
		return
	finished.connect(_on_finished)


func _on_finished(actor: PlayerApi) -> void:
	var is_lost: bool = low_sanity_target != null and actor.get_sanity_stage() >= low_sanity_stage
	await actor.stage.fade_out(fade_seconds)
	actor.stage.teleport_player_to(low_sanity_target if is_lost else target)
	await actor.stage.fade_in(fade_seconds)
