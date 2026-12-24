# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityComponent].
class_name SanityProfile
extends Profile

## Also start value when ∅ is saved.
@export var max_sanity: float = 100.0
## Start value when 0 was saved, e.g. dialogue that took last bit also ended level.
@export var sanity_after_zero: float = 30.0
@export var drain_per_second: float = 0.0
## Ratios (0 to 1, ascending) that split meter into zones.
@export var thresholds: PackedFloat32Array = PackedFloat32Array([0.25, 0.5, 0.75])


func check_values() -> bool:
	var is_valid: bool = true
	if max_sanity <= 0.0:
		Log.error("%s: max_sanity must be above 0, is %s" % [resource_path, max_sanity])
		is_valid = false
	var ascending: PackedFloat32Array = thresholds.duplicate()
	ascending.sort()
	if ascending != thresholds:
		Log.error("%s: thresholds must be ascending, zones are wrong" % resource_path)
		is_valid = false
	return is_valid
