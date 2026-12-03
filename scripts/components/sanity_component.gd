# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sanity meter. Changes through add_sanity/flat drain_per_second.
## Flat drain is scaled by Sanity Drain option, see [method GameSettings.get_sanity_drain_scale].
## Drain stops through pause_sanity_drain: locking interactions pause it
## ([signal InteractionComponent.interact_started], wired by [PlayerBody]),
## [SanityArea] while player is inside.
## Value is kept in save, see [method GameState.mirror_sanity] ∴ it survives level changes + restarts.
## W/o game state it starts at max_sanity every time.
class_name SanityComponent
extends Component

## Emitted on every change, also after saved value loaded.
signal changed(value: float, ratio: float)
## Emitted when ratio crosses one of thresholds, up/down.
signal zone_changed(zone: int)
signal depleted
## Emitted on hit, see take_sanity_damage. Not on slow drain ∴ effects react to hits only.
signal damaged(amount: float)

## Numbers, shared by every player w/ same profile. Player scene uses base:sanity.
@export var profile: SanityProfile = SanityProfile.new()

## Read only from profile, see [member SanityProfile.max_sanity].
var max_sanity: float:
	get:
		return profile.max_sanity
## Drain now: [member SanityProfile.drain_per_second] + what areas added (add_extra_drain). Read only.
var drain_per_second: float:
	get:
		return profile.drain_per_second + _extra_drain_per_second
## Read only from profile, see [member SanityProfile.thresholds].
var thresholds: PackedFloat32Array:
	get:
		return profile.thresholds

## Read only, change it through add_sanity/set_current_sanity_value.
var value: float
## Number of thresholds ratio is at/above. 0 = lowest zone.
var zone: int = 0

var _pause_count: int = 0
var _drain_scale: float = 1.0
# from drain areas player stands in, own ∵ profile is shared by every player
var _extra_drain_per_second: float = 0.0


func _physics_process(delta: float) -> void:
	if _pause_count > 0 or drain_per_second <= 0.0:
		return
	add_sanity(-drain_per_second * _drain_scale * delta)


func get_zone_count() -> int:
	return thresholds.size() + 1


## True when value_count = get_zone_count, else error naming user +
## values_name. For exports w/ 1 value /zone, index = zone.
func has_one_value_per_zone(value_count: int, user: Node, values_name: String) -> bool:
	if value_count == get_zone_count():
		return true
	Log.error("%s: %s needs %d entries, has %d" % [user.name, values_name, get_zone_count(), value_count])
	return false


func get_current_sanity_ratio() -> float:
	return value / max_sanity


## Loses amount sanity in one hit (enemy touch etc.) + emits damaged.
## Drain + dialogue costs use add_sanity ∴ they play ∅ hit effects.
func take_sanity_damage(amount: float) -> void:
	if amount <= 0.0:
		Log.error("take_sanity_damage(%s): amount must be above 0, use add_sanity to restore" % amount)
		return
	add_sanity(-amount)
	damaged.emit(amount)


## Adds amount (negative drains), clamped to 0 + max_sanity.
func add_sanity(amount: float) -> void:
	set_current_sanity_value(value + amount)


## Drain on top of profile while player stands in area, negative = less. Undo w/ -amount on leaving.
func add_extra_drain(amount: float) -> void:
	_extra_drain_per_second += amount


## Balance w/ resume_sanity_drain, safe to nest.
func pause_sanity_drain() -> void:
	_pause_count += 1


## Resumes drain once every caller has called resume_sanity_drain.
## Pushes error when called more often than pause_sanity_drain.
func resume_sanity_drain() -> void:
	if _pause_count == 0:
		Log.error("%s: resume_sanity_drain without matching pause_sanity_drain" % name)
		return
	_pause_count -= 1


## Sets meter to new_value, clamped to 0 + max_sanity.
## Mirrors it into save + emits changed +
## zone_changed + depleted when they apply. Same value does ∅.
func set_current_sanity_value(new_value: float) -> void:
	new_value = clampf(new_value, 0.0, max_sanity)
	# exact on purpose: is_equal_approx scales w/ value + swallows slow drain
	if new_value == value:
		return
	value = new_value
	# only mirrored: drain changes it every physics frame, file written in _exit_tree
	GameState.mirror_sanity(value)
	changed.emit(value, get_current_sanity_ratio())

	var new_zone: int = _get_sanity_zone_for_ratio(get_current_sanity_ratio())
	if new_zone != zone:
		zone = new_zone
		GameLog.write(&"sanity", "zone", zone, "at", "%.1f" % value)
		zone_changed.emit(zone)

	if value <= 0.0:
		GameLog.write(&"sanity", "depleted")
		depleted.emit()


func _on_ready() -> void:
	# here, not _on_setup: ratio below divides by it
	profile.check_values()
	value = max_sanity
	var saved: float = GameState.get_saved_sanity(max_sanity)
	# placeholder until FDD decides what sanity 0 does: level lost, restart refills
	# loading 0 would restart into meter that can never deplete again
	if saved > 0.0:
		value = minf(saved, max_sanity)
	zone = _get_sanity_zone_for_ratio(get_current_sanity_ratio())
	changed.emit(value, get_current_sanity_ratio())


# options only change in pause menu ∴ read again on unpause
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_drain_scale = GameSettings.get_sanity_drain_scale()


func _on_setup() -> void:
	_drain_scale = GameSettings.get_sanity_drain_scale()


# level change, restart + quit all free player ∴ this covers them
func _exit_tree() -> void:
	GameState.save()


# index after last threshold at/below ratio ∴ thresholds must be ascending
func _get_sanity_zone_for_ratio(ratio: float) -> int:
	return thresholds.bsearch(ratio, false)
