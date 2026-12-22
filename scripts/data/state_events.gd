# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Events [PlatformerMovementBase] sends to player [StateChart].
## ⚠ Must match transition events in player scenes, unknown one there errors on load.
class_name StateEvents
extends RefCounted

const DASH: StringName = &"dash"
const CROUCH: StringName = &"crouch"
const CROUCH_END: StringName = &"crouch_end"
const JUMP: StringName = &"jump"
const FALL: StringName = &"fall"
const LAND: StringName = &"land"
const WALL_SLIDE: StringName = &"wall_slide"
