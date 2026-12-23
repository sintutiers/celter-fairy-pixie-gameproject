# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Endless corridor: puts player back at target, in same place relative to it as to this zone. Only way out = turn around.
## Corridor must look + point same at both, as far as camera sees (corners hide rest).
## ⚠ Target sits outside zone, same height as zone.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
class_name LoopZone
extends PlayerZone

@export var target: Node3D
## Lets player through above this, see [method PlayerApi.get_sanity_stage]. 0 = always loops.
@export_range(0, 3) var min_sanity_stage: int = 0


func _ready() -> void:
	super()
	if not target:
		Log.error("%s: needs target, player walks through" % name)


func _on_player_entered(_body: Node3D, api: PlayerApi) -> void:
	if target and api.get_sanity_stage() >= min_sanity_stage:
		api.stage.teleport_player_by(target.global_position - global_position)
