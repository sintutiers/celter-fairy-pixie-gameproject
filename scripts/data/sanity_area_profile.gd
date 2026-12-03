# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityArea]. Base game default = base:sanity_area.
class_name SanityAreaProfile
extends Profile

@export var pauses_drain: bool = true
## Added to [member SanityComponent.drain_per_second] while inside. Pauses w/ normal
## drain ∴ sanctuary + locking interactions stop it too.
@export var extra_drain_per_second: float = 0.0
## Added to sanity on first entry. 0 = ∅.
@export var first_entry_sanity: float = 10.0
