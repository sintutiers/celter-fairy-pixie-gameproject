# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Area that changes sanity drain while player is inside. Defaults make sanctuary: drain paused + first entry restores sanity.
## pauses_drain off + extra_drain_per_second = thing that eats sanity, w/ sound = player hears it does.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
class_name SanityArea
extends PlayerZone

const DEFAULT_PROFILE_ID: String = "base:sanity_area"
const SILENT_VOLUME_DB: float = -60.0
## ∅ = DEFAULT_PROFILE_ID.
@export var profile: SanityAreaProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile
## First entry stays used after reload. Must be unique within level, ∅ = not saved.
@export var persistent_id: String = ""

# also covers play w/o game state
var _has_been_entered: bool = false
# null when profile has ∅ sound
var _sound_player: AudioStreamPlayer
var _sound_tween: Tween


func _ready() -> void:
	super()
	GameState.check_persistent_id(self, persistent_id)
	if profile.sound:
		_sound_player = AudioStreamPlayer.new()
		_sound_player.stream = profile.sound
		_sound_player.bus = profile.sound_bus
		add_child(_sound_player)


func _on_player_entered(body: Node3D, api: PlayerApi) -> void:
	var sanity: SanityComponent = _get_sanity_component_of_player(body, api)
	if not sanity:
		return
	if profile.pauses_drain:
		sanity.pause_sanity_drain()
	sanity.add_extra_drain(profile.extra_drain_per_second)
	GameLog.write(&"sanity", "entered", str(name), "drain per second", sanity.drain_per_second)
	_restore_sanity_on_first_entry(sanity)
	if _sound_player:
		_sound_player.volume_db = profile.sound_volume_db.x
		_sound_player.play()
		_fade_sound_to(profile.sound_volume_db.y, profile.sound_rise_time)


func _on_player_exited(body: Node3D, api: PlayerApi) -> void:
	var sanity: SanityComponent = _get_sanity_component_of_player(body, api)
	if not sanity:
		return
	if profile.pauses_drain:
		sanity.resume_sanity_drain()
	sanity.add_extra_drain(-profile.extra_drain_per_second)
	GameLog.write(&"sanity", "left", str(name), "drain per second", sanity.drain_per_second)
	if _sound_player:
		_fade_sound_to(SILENT_VOLUME_DB, profile.sound_fade_time)
		_sound_tween.tween_callback(_sound_player.stop)


func _fade_sound_to(volume_db: float, seconds: float) -> void:
	if _sound_tween:
		_sound_tween.kill()
	_sound_tween = create_tween()
	_sound_tween.tween_property(_sound_player, "volume_db", volume_db, seconds)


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


## Level flag, see persistent_id.
func get_entered_flag_key() -> String:
	return SaveKeys.SANCTUARY_ENTERED_FLAG_PREFIX + persistent_id


func _get_sanity_component_of_player(body: Node3D, api: PlayerApi) -> SanityComponent:
	if not api.sanity:
		Log.error("%s: %s has no SanityComponent, area does nothing" % [name, body.name])
		return null
	return api.sanity
