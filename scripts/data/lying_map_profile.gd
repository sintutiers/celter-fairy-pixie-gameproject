# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [LyingMap]. Base game default = base:lying_map.
class_name LyingMapProfile
extends Profile

## Board face size in metres.
@export var board_size: Vector2 = Vector2(3, 4)
## Highest sanity zone map lies in.
@export var lying_zone: int = 1
