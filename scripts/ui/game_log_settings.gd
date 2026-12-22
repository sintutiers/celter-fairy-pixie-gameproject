# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sets [member GameLog.channels] when game scene starts ∴ they can be changed in inspector of [code]game.tscn[/code].
extends Node

## Channel left out keeps its default, unknown one is error.
@export var channels: Dictionary[StringName, bool] = {}


# not _ready: levels load in their own _ready + should log from first line
func _enter_tree() -> void:
	for channel: StringName in channels:
		if not GameLog.channels.has(channel):
			Log.error("no log channel '%s'" % channel)
			continue
		GameLog.channels[channel] = channels[channel]
