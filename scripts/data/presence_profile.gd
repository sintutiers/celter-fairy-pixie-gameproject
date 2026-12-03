# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [Presence]. Base game default = base:presence.
class_name PresenceProfile
extends Profile

## Lowest zone parent exists in. 0 = lowest.
@export var min_zone: int = 0
## Highest zone parent exists in.
@export var max_zone: int = 1
## On = also needs bankrupt/dick, rechecked on every [signal GameStateEvents.fact_changed].
@export var needs_bad_standing: bool = false
## Keys counted for debt + opinion, same as in dialogue [code]add_debt_to("<npc>", 1)[/code].
@export var npcs: PackedStringArray = PackedStringArray(["fairy", "tree", "wren", "hedge", "magpie"])
## Total debt that counts as bankrupt.
@export var bankrupt_at: int = 3
## Total opinion that counts as being a dick.
@export var dick_at: int = -3
