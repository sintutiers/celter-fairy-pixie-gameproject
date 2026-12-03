# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Area that changes sanity drain while player is inside. Defaults make sanctuary:
## drain paused + first entry restores first_entry_sanity, once /area.
## W/ pauses_drain off + extra_drain_per_second set it is
## thing that eats sanity when player is close.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
class_name SanityArea
extends PlayerZone

const DEFAULT_PROFILE_ID: String = "base:sanity_area"
## Numbers, shared by everything w/ same profile. ∅ = DEFAULT_PROFILE_ID.
@export var profile: SanityAreaProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile
## Saves first entry /level in [LevelState] ∴ it stays used after reload.
## Must be unique within level. ∅ = used again every time level loads.
@export var persistent_id: String = ""

# also covers play w/o game state, where ∅ is saved
var _has_been_entered: bool = false


func _ready() -> void:
	super()
	GameState.check_persistent_id(self, persistent_id)


func _on_player_entered(body: Node3D, api: PlayerApi) -> void:
	var sanity: SanityComponent = _get_sanity_component_of_player(body, api)
	if not sanity:
		return
	if profile.pauses_drain:
		sanity.pause_sanity_drain()
	sanity.add_extra_drain(profile.extra_drain_per_second)
	GameLog.write(&"sanity", "entered", str(name), "drain per second", sanity.drain_per_second)
	_restore_sanity_on_first_entry(sanity)


func _on_player_exited(body: Node3D, api: PlayerApi) -> void:
	var sanity: SanityComponent = _get_sanity_component_of_player(body, api)
	if not sanity:
		return
	if profile.pauses_drain:
		sanity.resume_sanity_drain()
	sanity.add_extra_drain(-profile.extra_drain_per_second)
	GameLog.write(&"sanity", "left", str(name), "drain per second", sanity.drain_per_second)


func _restore_sanity_on_first_entry(sanity: SanityComponent) -> void:
	if _has_been_entered or profile.first_entry_sanity == 0.0:
		return
	_has_been_entered = true
	if persistent_id != "" and GameState.has_game_state():
		if GameState.get_placed_level_flag(self, get_entered_flag_key()):
			return
		GameState.set_placed_level_flag(self, get_entered_flag_key())
	GameLog.write(&"sanity", "first entry of", str(name), profile.first_entry_sanity)
	sanity.add_sanity(profile.first_entry_sanity)


## Level flag set on first entry, see persistent_id.
func get_entered_flag_key() -> String:
	return SaveKeys.SANCTUARY_ENTERED_FLAG_PREFIX + persistent_id


func _get_sanity_component_of_player(body: Node3D, api: PlayerApi) -> SanityComponent:
	if not api.sanity:
		Log.error("%s: %s has no SanityComponent, area does nothing" % [name, body.name])
		return null
	return api.sanity
