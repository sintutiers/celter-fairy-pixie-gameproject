# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Parent exists only while player is bankrupt (total debt >= [member bankrupt_at]) or a dick
## (total opinion <= [member dick_at]), summed over [member npcs].
## GDD: debt bankruptcy = soft fail forward into different path. FDD: different world when your a dick?
## Read once on ready ∵ facts have ∅ signal + change in other rooms.
## @experimental: Prototype for FDD questions, see questions rooms.
class_name StandingPresence
extends Node

## Keys counted for debt + opinion, same as in dialogue [code]add_debt_to("<npc>", 1)[/code].
@export var npcs: PackedStringArray = PackedStringArray(["fairy", "tree", "wren", "hedge", "magpie"])
## Total debt that counts as bankrupt.
@export var bankrupt_at: int = 3
## Total opinion that counts as being a dick.
@export var dick_at: int = -3


func _ready() -> void:
	var parent: Node3D = get_parent() as Node3D
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not parent or not api:
		Log.error("%s: needs Node3D parent + player in scene" % name)
		return
	var debt: int = 0
	var opinion: int = 0
	for npc: String in npcs:
		debt += api.get_debt_to(npc)
		opinion += api.get_opinion(npc)
	var exists: bool = debt >= bankrupt_at or opinion <= dick_at
	parent.visible = exists
	# same as SanityZonePresence: disabled bodies + areas leave physics
	parent.set_deferred(&"process_mode", PROCESS_MODE_INHERIT if exists else PROCESS_MODE_DISABLED)
