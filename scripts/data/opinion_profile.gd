# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [OpinionBehavior]. Base game default = base:opinion.
class_name OpinionProfile
extends Profile

## Opinion it starts following at.
@export var likes_at: int = 1
## Opinion it starts avoiding at.
@export var dislikes_at: int = -1
## Follow stops this close, in metres.
@export var follow_distance: float = 2.5
## Keeps at least this far when avoiding, in metres.
@export var avoid_distance: float = 6.0
## Metres /second.
@export var speed: float = 2.0
## Max metres from start position.
@export var home_radius: float = 8.0
