# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sanity meter, saved through [method GameState.mirror_sanity].
## Flat drain is scaled by Sanity Drain option + stops during locking interactions/inside [SanityArea].
class_name SanityComponent
extends Component

## Also after saved value loaded.
signal changed(value: float, ratio: float)
## Ratio crossed one of thresholds.
signal zone_changed(zone: int)
signal depleted
## Only from take_sanity_damage ∴ effects react to hits, not to drain.
signal damaged(amount: float)

## Player scene uses base:sanity.
@export var profile: SanityProfile = SanityProfile.new()

var max_sanity: float:
	get:
		return profile.max_sanity
## [member SanityProfile.drain_per_second] + add_extra_drain.
var drain_per_second: float:
	get:
		return profile.drain_per_second + _extra_drain_per_second
var thresholds: PackedFloat32Array:
	get:
		return profile.thresholds

## Clamped to 0 + max_sanity. Change is saved + emits changed, zone_changed + depleted when they apply.
var value: float:
	set(new_value):
		new_value = clampf(new_value, 0.0, max_sanity)
		# is_equal_approx scales w/ value + would swallow slow drain
		if new_value == value:
			return
		value = new_value
		# changes every physics frame ∴ file is only written in _exit_tree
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
## Number of thresholds ratio is at/above, 0 = lowest.
var zone: int = 0

var _pause_count: int = 0
var _drain_scale: float = 1.0
# not in profile ∵ that is shared by every player
var _extra_drain_per_second: float = 0.0


func _physics_process(delta: float) -> void:
	if _pause_count > 0 or drain_per_second <= 0.0:
		return
	add_sanity(-drain_per_second * _drain_scale * delta)


func get_zone_count() -> int:
	return thresholds.size() + 1


## Pushes error naming user + values_name when not. For exports w/ 1 value /zone.
func has_one_value_per_zone(value_count: int, user: Node, values_name: String) -> bool:
	if value_count == get_zone_count():
		return true
	Log.error("%s: %s needs %d entries, has %d" % [user.name, values_name, get_zone_count(), value_count])
	return false


func get_current_sanity_ratio() -> float:
	return value / max_sanity


## 1 hit (enemy touch etc.). Drain + dialogue costs use add_sanity ∴ play ∅ hit effects.
func take_sanity_damage(amount: float) -> void:
	if amount <= 0.0:
		Log.error("take_sanity_damage(%s): amount must be above 0, use add_sanity to restore" % amount)
		return
	add_sanity(-amount)
	damaged.emit(amount)


## Negative drains.
func add_sanity(amount: float) -> void:
	value += amount


## On top of profile, negative = less. Undo w/ -amount on leaving.
func add_extra_drain(amount: float) -> void:
	_extra_drain_per_second += amount


## Nests, balance w/ resume_sanity_drain.
func pause_sanity_drain() -> void:
	_pause_count += 1


## Drain resumes once every pause is undone, more calls than pauses = error.
func resume_sanity_drain() -> void:
	if _pause_count == 0:
		Log.error("%s: resume_sanity_drain without matching pause_sanity_drain" % name)
		return
	_pause_count -= 1


func _on_ready() -> void:
	# before _on_setup ∵ value setter divides by max_sanity
	profile.check_values()
	var saved: float = GameState.get_saved_sanity(max_sanity)
	# placeholder until FDD decides what sanity 0 does: restart refills,
	# loading 0 would start w/ meter that can never deplete again
	value = saved if saved > 0.0 else max_sanity


# options only change in pause menu
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_drain_scale = GameSettings.get_sanity_drain_scale()


func _on_setup() -> void:
	_drain_scale = GameSettings.get_sanity_drain_scale()


# level change, restart + quit all end here
func _exit_tree() -> void:
	GameState.save()


# thresholds must be ascending
func _get_sanity_zone_for_ratio(ratio: float) -> int:
	return thresholds.bsearch(ratio, false)
