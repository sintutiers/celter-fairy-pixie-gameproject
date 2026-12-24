# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Unpaid debt gets called in at bad time (GDD Debt Ledger): player owes creditor + sanity drops to/below call_zone
## > parent [InteractableThing] appears next to player + talks. Its dialogue decides what calling in costs.
## Player busy/in dialogue/at sanity 0 = skipped, next drop tries again.
## @experimental: Prototype for FDD questions, see showcase 22_Endings.
class_name DebtCollector
extends ThingBehavior

## Name like in dialogue [code]add_debt_to("<creditor>", 1)[/code].
@export var creditor: String = ""
const DEFAULT_PROFILE_ID: String = "base:debt_collector"
## ∅ = DEFAULT_PROFILE_ID.
@export var profile: DebtCollectorProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile

var _thing: InteractableThing
var _interaction: InteractionComponent


func _on_behavior_ready() -> void:
	_thing = _parent as InteractableThing
	_interaction = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	if not _thing or not _interaction or not _api.sanity or creditor == "":
		Log.error("%s: needs InteractableThing parent, creditor + player w/ interaction + sanity" % name)
		return
	_api.sanity.zone_changed.connect(_on_sanity_zone_changed)


func _on_sanity_zone_changed(zone: int) -> void:
	# 1 big hit to 0: zone changes before depleted ∴ else it talks over SanityZeroRule
	if _api.get_sanity() <= 0.0:
		return
	if zone > profile.call_zone or _api.get_debt_to(creditor) <= 0 or _interaction.is_locked:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var toward_camera: Vector3 = camera.global_position - _player.global_position if camera else Vector3.BACK
	toward_camera.y = 0.0
	var spot: Vector3 = _player.global_position + toward_camera.normalized() * profile.distance
	_thing.global_position = Vector3(spot.x, _thing.global_position.y, spot.z)
	_interaction.execute_interaction_with_thing(_thing)
