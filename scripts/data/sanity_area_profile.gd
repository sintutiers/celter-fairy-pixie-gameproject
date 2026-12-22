# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [SanityArea].
class_name SanityAreaProfile
extends Profile

@export var pauses_drain: bool = true
## Added to normal drain while inside, pauses w/ it.
@export var extra_drain_per_second: float = 0.0
@export var first_entry_sanity: float = 10.0
