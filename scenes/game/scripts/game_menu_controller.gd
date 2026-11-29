# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Maaack pause menu controller + journal key: Esc opens menu on last tab, J opens same
## menu on journal tab at last [ExplanationZone] walked into, see pause_menu.gd.
## Lives in game.tscn ∴ level run alone (F6) has no menu.
extends "res://addons/maaacks_game_template/base/nodes/utilities/pause_menu_controller.gd"

## Opens menu on journal tab.
const JOURNAL_ACTION: StringName = &"journal"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(JOURNAL_ACTION) and not pause_menu.visible:
		pause_menu.show_journal(ExplanationZone.last_entered_fact_key)
		get_viewport().set_input_as_handled()
		pause()
		return
	super._unhandled_input(event)
