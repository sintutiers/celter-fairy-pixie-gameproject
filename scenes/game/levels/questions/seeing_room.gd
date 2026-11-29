# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Room for what player sees of own state: HUD meter mode, lying map, journal, fake items.
## @experimental: Prototype for FDD questions, see questions rooms.
extends "res://scenes/game/levels/level.gd"

## Meter pads switch.
@export var sanity_meter: SanityMeter


func _ready() -> void:
	super._ready()
	if not sanity_meter:
		Log.error("%s: needs sanity_meter" % name)


## Pads call it w/ [enum SanityMeter.ShownWhen] as bind.
func set_meter_shown_when(value: SanityMeter.ShownWhen) -> void:
	sanity_meter.set_shown_when(value)
