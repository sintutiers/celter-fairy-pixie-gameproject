# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Area that changes sanity drain while player is inside. Defaults make sanctuary:
## drain paused + first entry restores [member first_entry_sanity], once /area.
## W/ [member pauses_drain] off + [member extra_drain_per_second] set it is
## thing that eats sanity when player is close.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
class_name SanityArea
extends PlayerZone

## Stops sanity drain while inside, see [method SanityComponent.pause_sanity_drain].
@export var pauses_drain: bool = true
## Added to [member SanityComponent.drain_per_second] while inside. Pauses w/ normal
## drain ∴ sanctuary + locking interactions stop it too.
@export var extra_drain_per_second: float = 0.0
## Added to sanity on first entry. 0 = ∅.
@export var first_entry_sanity: float = 10.0
## Saves first entry /level in [LevelState] ∴ it stays used after reload.
## Must be unique within level. ∅ = used again every time level loads.
@export var persistent_id: String = ""

# also covers play w/o game state, where ∅ is saved
var _has_been_entered: bool = false


func _ready() -> void:
	super()
	GameState.check_persistent_id_is_unique(self, persistent_id)


func _on_player_entered(body: Node3D, api: PlayerApi) -> void:
	var sanity: SanityComponent = _get_sanity_component_of_player(body, api)
	if not sanity:
		return
	if pauses_drain:
		sanity.pause_sanity_drain()
	sanity.drain_per_second += extra_drain_per_second
	GameLog.write(&"sanity", "entered", str(name), "drain per second", sanity.drain_per_second)
	_restore_sanity_on_first_entry(sanity)


func _on_player_exited(body: Node3D, api: PlayerApi) -> void:
	var sanity: SanityComponent = _get_sanity_component_of_player(body, api)
	if not sanity:
		return
	if pauses_drain:
		sanity.resume_sanity_drain()
	sanity.drain_per_second -= extra_drain_per_second
	GameLog.write(&"sanity", "left", str(name), "drain per second", sanity.drain_per_second)


func _restore_sanity_on_first_entry(sanity: SanityComponent) -> void:
	if _has_been_entered or first_entry_sanity == 0.0:
		return
	_has_been_entered = true
	if persistent_id != "" and GameState.has_game_state():
		if GameState.get_placed_level_flag(self, get_entered_flag_key()):
			return
		GameState.set_placed_level_flag(self, get_entered_flag_key())
	GameLog.write(&"sanity", "first entry of", str(name), first_entry_sanity)
	sanity.add_sanity(first_entry_sanity)


# old class name stays in key: changing it breaks saves
## Level flag set on first entry, see [member persistent_id].
func get_entered_flag_key() -> String:
	return "sanctuary." + persistent_id


func _get_sanity_component_of_player(body: Node3D, api: PlayerApi) -> SanityComponent:
	if not api.sanity:
		Log.error("%s: %s has no SanityComponent, area does nothing" % [name, body.name])
		return null
	return api.sanity
