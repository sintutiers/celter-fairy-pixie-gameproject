# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Parent exists only from [member min_zone] to [member max_zone] ([member SanityComponent.zone])
## + w/ [member needs_bad_standing] only while player is bankrupt (total debt >= [member bankrupt_at])
## or a dick (total opinion <= [member dick_at]), summed over [member npcs].
## Outside: hidden + [constant Node.PROCESS_MODE_DISABLED] ∴ its bodies + areas leave physics
## ([member CollisionObject3D.disable_mode]): ∅ touch, ∅ interact, walls let player through.
## For things only low sanity sees (fake enemies + items), things it takes away (false wall)
## + paths for bad standing (GDD: debt bankruptcy = soft fail forward, FDD: different world when your a dick?).
## @experimental: Prototype for FDD questions, see showcase.
class_name Presence
extends ThingBehavior

## Lowest zone parent exists in. 0 = lowest.
@export var min_zone: int = 0
## Highest zone parent exists in.
@export var max_zone: int = 1
@export_group("Standing")
## On = also needs bankrupt/dick, rechecked on every [signal GameStateEvents.fact_changed].
@export var needs_bad_standing: bool = false
## Keys counted for debt + opinion, same as in dialogue [code]add_debt_to("<npc>", 1)[/code].
@export var npcs: PackedStringArray = PackedStringArray(["fairy", "tree", "wren", "hedge", "magpie"])
## Total debt that counts as bankrupt.
@export var bankrupt_at: int = 3
## Total opinion that counts as being a dick.
@export var dick_at: int = -3


func _on_behavior_ready() -> void:
	if not _api.sanity:
		Log.error("%s: needs player w/ SanityComponent" % name)
		return
	# disabled parent disables this too, signals still arrive
	_api.sanity.zone_changed.connect(_update_presence.unbind(1))
	if needs_bad_standing:
		GameState.events.fact_changed.connect(_update_presence.unbind(2))
	# player sits before this in tree ∴ its zone is already loaded
	_update_presence()


func _update_presence() -> void:
	var zone: int = _api.sanity.zone
	var exists: bool = zone >= min_zone and zone <= max_zone and (not needs_bad_standing or _has_bad_standing())
	_parent.visible = exists
	# deferred: zone changes during physics step, bodies leave space after it
	_parent.set_deferred(&"process_mode", PROCESS_MODE_INHERIT if exists else PROCESS_MODE_DISABLED)


func _has_bad_standing() -> bool:
	var debt: int = 0
	var opinion: int = 0
	for npc: String in npcs:
		debt += _api.get_debt_to(npc)
		opinion += _api.get_opinion(npc)
	return debt >= bankrupt_at or opinion <= dick_at
