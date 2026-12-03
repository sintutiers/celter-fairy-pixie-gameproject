# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Parent exists only from min_zone to max_zone ([member SanityComponent.zone])
## + w/ needs_bad_standing only while player is bankrupt (total debt >= bankrupt_at)
## or a dick (total opinion <= dick_at), summed over npcs.
## Outside: hidden + PROCESS_MODE_DISABLED ∴ its bodies + areas leave physics
## ([member CollisionObject3D.disable_mode]): ∅ touch, ∅ interact, walls let player through.
## For things only low sanity sees (fake enemies + items), things it takes away (false wall)
## + paths for bad standing (GDD: debt bankruptcy = soft fail forward, FDD: different world when your a dick?).
## @experimental: Prototype for FDD questions, see showcase.
class_name Presence
extends ThingBehavior

const DEFAULT_PROFILE_ID: String = "base:presence"
## Numbers, shared by everything w/ same profile. ∅ = DEFAULT_PROFILE_ID.
@export var profile: PresenceProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile


func _on_behavior_ready() -> void:
	if not _api.sanity:
		Log.error("%s: needs player w/ SanityComponent" % name)
		return
	# disabled parent disables this too, signals still arrive
	_api.sanity.zone_changed.connect(_update_presence.unbind(1))
	if profile.needs_bad_standing:
		GameState.events.fact_changed.connect(_update_presence.unbind(2))
	# player sits before this in tree ∴ its zone is already loaded
	_update_presence()


func _update_presence() -> void:
	var zone: int = _api.sanity.zone
	var exists: bool = zone >= profile.min_zone and zone <= profile.max_zone and (not profile.needs_bad_standing or _has_bad_standing())
	_parent.visible = exists
	# deferred: zone changes during physics step, bodies leave space after it
	_parent.set_deferred(&"process_mode", PROCESS_MODE_INHERIT if exists else PROCESS_MODE_DISABLED)


func _has_bad_standing() -> bool:
	var debt: int = 0
	var opinion: int = 0
	for npc: String in profile.npcs:
		debt += _api.get_debt_to(npc)
		opinion += _api.get_opinion(npc)
	return debt >= profile.bankrupt_at or opinion <= profile.dick_at
