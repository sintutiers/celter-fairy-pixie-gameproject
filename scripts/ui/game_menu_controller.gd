# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Maaack pause menu controller + journal + controls keys: Esc opens menu on last tab, J opens same
## menu on journal tab at last [ExplanationZone] walked into, see pause_menu.gd. F1 opens controls popup again.
## Lives in game.tscn ∴ level run alone (F6) has no menu.
extends "res://addons/maaacks_game_template/base/nodes/utilities/pause_menu_controller.gd"

## Opens menu on journal tab.
const JOURNAL_ACTION: StringName = &"journal"
const CONTROLS_ACTION: StringName = &"controls"

## Maaack tutorial_manager.gd w/ controls popup, same popup tutorial level opens at start.
@export var controls_tutorial_manager: Node


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(JOURNAL_ACTION) and not pause_menu.visible:
		pause_menu.show_journal(ExplanationZone.last_entered_fact_key)
		get_viewport().set_input_as_handled()
		pause()
		return
	if event.is_action_pressed(CONTROLS_ACTION) and controls_tutorial_manager:
		get_viewport().set_input_as_handled()
		controls_tutorial_manager.open_tutorials()
		return
	super._unhandled_input(event)


func _ready() -> void:
	super()
	if not controls_tutorial_manager:
		Log.error("%s: no controls_tutorial_manager, %s key does nothing" % [name, CONTROLS_ACTION])
