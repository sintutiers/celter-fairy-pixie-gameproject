# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [Presence].
class_name PresenceProfile
extends Profile

## Lowest sanity zone parent exists in, 0 = lowest.
@export var min_zone: int = 0
## Highest sanity zone parent exists in.
@export var max_zone: int = 1
## Also needs bankrupt_at/dick_at to be reached.
@export var needs_bad_standing: bool = false
## Whose opinion counts, names like in dialogue [code]add_opinion("<npc>", 1)[/code].
@export var npcs: PackedStringArray = PackedStringArray(["fairy", "tree", "wren", "hedge", "magpie"])
## See [method PlayerApi.get_total_debt].
@export var bankrupt_at: int = 3
## Total opinion.
@export var dick_at: int = -3
