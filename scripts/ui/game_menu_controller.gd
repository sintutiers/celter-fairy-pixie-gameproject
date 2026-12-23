# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Menu keys: Esc pause menu, Tab [PlayerBook] on last tab, J its memories at last [ExplanationZone] walked into, F1 controls popup.
## No book before [constant SaveKeys.BOOK_FACT] is set.
## Lives in game.tscn ∴ level run alone (F6) has no menus.
extends "res://addons/maaacks_game_template/base/nodes/utilities/pause_menu_controller.gd"

const BOOK_ACTION: StringName = &"book"
const JOURNAL_ACTION: StringName = &"journal"
const CONTROLS_ACTION: StringName = &"controls"

@export var player_book_scene: PackedScene
## Maaack tutorial_manager.gd w/ controls popup, same one showcase opens on load.
@export var controls_tutorial_manager: Node

var _player_book: PlayerBook


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(BOOK_ACTION) and GameState.get_fact(SaveKeys.BOOK_FACT):
		get_viewport().set_input_as_handled()
		_player_book.show()
		return
	if event.is_action_pressed(JOURNAL_ACTION) and GameState.get_fact(SaveKeys.BOOK_FACT):
		get_viewport().set_input_as_handled()
		_player_book.show_journal(ExplanationZone.last_entered_fact_key)
		_player_book.show()
		return
	if event.is_action_pressed(CONTROLS_ACTION) and controls_tutorial_manager:
		get_viewport().set_input_as_handled()
		controls_tutorial_manager.open_tutorials()
		return
	super._unhandled_input(event)


func _ready() -> void:
	super()
	_player_book = player_book_scene.instantiate() as PlayerBook
	_player_book.hide()
	# like pause menu, scene root is still busy adding children
	get_tree().current_scene.add_child.call_deferred(_player_book)
	GameState.events.mirror_requested.connect(_on_mirror_requested)
	if not controls_tutorial_manager:
		Log.error("%s: no controls_tutorial_manager, %s key does nothing" % [name, CONTROLS_ACTION])


func _on_mirror_requested() -> void:
	await DialogueManager.dialogue_ended
	# key that closed balloon would press button in book too
	await get_tree().process_frame
	# show first, it unhides mirror tab
	_player_book.show()
	_player_book.show_mirror()
