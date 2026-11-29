# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Abilities per zone answer (FDD Movement: which abilities stay per zone, tie to level design?):
## inside, player moves w/ copy of own [MovementProfile] w/ [member overrides] set, own one back on exit.
## Grants (double jump, dash)/takes (speed, jump height) only here ∴ level design decides, not progression.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
## @experimental: Prototype for FDD questions, see showcase 23_Quicksand.
class_name MovementZone
extends PlayerZone

## [MovementProfile] property name > value inside, e.g. [code]{ &"max_dashes": 1 }[/code].
@export var overrides: Dictionary[StringName, Variant] = { }

# own profile of each movement inside, back on exit
var _own_profiles: Dictionary[PlatformerMovementBase, MovementProfile] = { }


func _ready() -> void:
	super()
	var profile: MovementProfile = MovementProfile.new()
	for property: StringName in overrides:
		if not property in profile:
			Log.error("%s: MovementProfile has no %s" % [name, property])


func _on_player_entered(body: Node3D, _api: PlayerApi) -> void:
	var movement: PlatformerMovementBase = Component.find_descendant_of_type(body, PlatformerMovementBase) as PlatformerMovementBase
	if not movement:
		Log.error("%s: %s has no movement component, zone does nothing" % [name, body.name])
		return
	_own_profiles[movement] = movement.profile
	# own copy: profile resource is shared, see TDD rule 15
	var zone_profile: MovementProfile = movement.profile.duplicate()
	for property: StringName in overrides:
		zone_profile.set(property, overrides[property])
	movement.profile = zone_profile


func _on_player_exited(body: Node3D, _api: PlayerApi) -> void:
	var movement: PlatformerMovementBase = Component.find_descendant_of_type(body, PlatformerMovementBase) as PlatformerMovementBase
	if movement and movement in _own_profiles:
		movement.profile = _own_profiles[movement]
		_own_profiles.erase(movement)
