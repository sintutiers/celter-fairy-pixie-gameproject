# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Tuning for [OpinionBehavior].
class_name OpinionProfile
extends Profile

## Follows from this opinion up.
@export var likes_at: int = 1
## Avoids from this opinion down.
@export var dislikes_at: int = -1
## Stops this close, in metres.
@export var follow_distance: float = 2.5
## Metres.
@export var avoid_distance: float = 6.0
## Metres /second.
@export var speed: float = 2.0
## Max metres from start position.
@export var home_radius: float = 8.0
