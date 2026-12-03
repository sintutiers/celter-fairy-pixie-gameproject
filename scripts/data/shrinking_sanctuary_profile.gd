# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [ShrinkingSanctuary]. Base game default = base:shrinking_sanctuary.
class_name ShrinkingSanctuaryProfile
extends Profile

## Tasks until it dies. Each done one takes same share of radius.
@export var tasks: int = 3
## Seconds /shrink.
@export var shrink_time: float = 2.0
