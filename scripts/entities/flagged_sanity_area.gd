# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [SanityArea] that is only there between 2 level flags, e.g. loud ground around root while it is open.
class_name FlaggedSanityArea
extends SanityArea

## On once set, off again when unset. ∅ = from start.
@export var on_flag: String = ""
## Off for good once set, e.g. "thing.<persistent_id>" of [InteractableThing] player came for. ∅ = never.
@export var off_flag: String = ""
## Shows how far area goes, hidden while off. ∅ = none.
@export var ground: Node3D


func _ready() -> void:
	super()
	GameState.events.level_flag_changed.connect(_on_level_flag_changed)
	_update_area()


func _on_level_flag_changed(_level_path: String, flag: String, _value: bool) -> void:
	if flag in [on_flag, off_flag]:
		_update_area()


func _update_area() -> void:
	var is_on: bool = on_flag == "" or GameState.get_placed_level_flag(self, on_flag)
	if off_flag != "" and GameState.get_placed_level_flag(self, off_flag):
		is_on = false
	# off emits body_exited ∴ extra drain is taken back
	set_deferred(&"monitoring", is_on)
	if ground:
		ground.visible = is_on
