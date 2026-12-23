# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Popup of [ExplanationZone] player walked into, next zone replaces it. Hidden during dialogue.
## Zone decides if walk in opens it ([method ExplanationZone.register_walk_in]), after that TOGGLE_ACTION does.
## While open it takes every key: left/right + accept turn pages, TOGGLE_ACTION/cancel close,
## JOURNAL_ACTION closes + opens journal on this entry, BOOK_ACTION on last tab. Click on box turns page, outside closes/reopens.
## @experimental: Placeholder look until art direction is decided.
class_name ExplanationPanel
extends Control

## Closes/reopens text of last zone.
const TOGGLE_ACTION: StringName = &"explanation_toggle"
## Opens memories in [PlayerBook], see game_menu_controller.gd.
const JOURNAL_ACTION: StringName = &"journal"
const BOOK_ACTION: StringName = &"book"

var _last_entered_zone: ExplanationZone
var _zones_inside: Array[ExplanationZone] = []
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0
var _is_open: bool = false
var _is_dialogue_running: bool = false
# ∴ pause of pause menu is never undone here
var _is_pausing_game: bool = false
# this visit ∴ click outside may reopen it, else clicks stay interact
var _was_auto_opened: bool = false
var _pauses_while_open: bool = false
# ∅ = no 3D player
var _interaction: InteractionComponent
# ∅ = no 3D player
var _player_input: PlayerInputComponent

@onready var _box: Control = %Box
@onready var _page_view: PageView = %PageView


func _ready() -> void:
	hide()
	for zone: ExplanationZone in get_tree().get_nodes_in_group(ExplanationZone.GROUP):
		zone.player_entered.connect(_on_zone_player_entered)
		zone.player_exited.connect(_on_zone_player_exited)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	# clicks go to box, see _on_box_gui_input
	_page_view.text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_view.previous_button.pressed.connect(func() -> void: _show_page(_page_index - 1))
	_page_view.next_button.pressed.connect(_show_next_page_or_close)
	_box.gui_input.connect(_on_box_gui_input)
	_interaction = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	_player_input = Component.find_local_player_component(get_tree(), PlayerInputComponent) as PlayerInputComponent
	for action: StringName in [TOGGLE_ACTION, JOURNAL_ACTION, BOOK_ACTION]:
		if not InputMap.has_action(action):
			Log.error("%s: no input action '%s'" % [name, action])


# only clicks outside box get here ∵ box stops mouse
func _gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		# thing in reach: not accepted ∴ player input gets click in _unhandled_input
		if not _box.visible and _interaction and _interaction.nearest_interactable:
			return
		_set_popup_open(not _box.visible)
		accept_event()


func _on_box_gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		_show_next_page_or_close()
		_box.accept_event()


# _input ∴ open popup gets keys before pause menu + GUI focus
func _input(event: InputEvent) -> void:
	if not _is_box_shown() or event is InputEventMouse:
		return
	# console stays reachable for debugging
	if event.is_action(&"limbo_console_toggle"):
		return
	if event.is_action_pressed(JOURNAL_ACTION) or event.is_action_pressed(BOOK_ACTION):
		# not handled ∴ menu controller sees it next
		_set_popup_open(false)
		return
	if event.is_action_pressed(TOGGLE_ACTION) or event.is_action_pressed(&"ui_cancel"):
		_set_popup_open(false)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_accept"):
		_show_next_page_or_close()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_show_page(_page_index - 1)
	# every other key too
	get_viewport().set_input_as_handled()


# open popup takes keys in _input ∴ only closed one gets here
func _unhandled_input(event: InputEvent) -> void:
	if _last_entered_zone and not _is_dialogue_running and event.is_action_pressed(TOGGLE_ACTION):
		_set_popup_open(true)
		get_viewport().set_input_as_handled()


func _on_zone_player_entered(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_zones_inside.append(zone)
	_last_entered_zone = zone
	var written_text: String = Journal.get_written_text(zone.text)
	_page_view.title_label.text = Journal.get_title(written_text)
	_pages = Journal.get_pages(written_text)
	_show_page(0)
	var walk_in_open: ExplanationZone.WalkInOpen = zone.register_walk_in(GameSettings.has_auto_explanations())
	_was_auto_opened = walk_in_open != ExplanationZone.WalkInOpen.NONE
	_set_popup_open(_was_auto_opened, walk_in_open == ExplanationZone.WalkInOpen.PAUSING)


func _on_zone_player_exited(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_apply_popup_state()


func _on_dialogue_started(_resource: DialogueResource) -> void:
	_is_dialogue_running = true
	_apply_popup_state()


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	_is_dialogue_running = false
	_apply_popup_state()


func _show_next_page_or_close() -> void:
	if _page_index < _pages.size() - 1:
		_show_page(_page_index + 1)
	else:
		_set_popup_open(false)


func _show_page(index: int) -> void:
	_page_index = clampi(index, 0, _pages.size() - 1)
	_page_view.show_page(_pages[_page_index], _page_index, _pages.size())
	_page_view.previous_button.visible = _pages.size() > 1
	_page_view.page_label.visible = _pages.size() > 1
	_page_view.previous_button.disabled = _page_index == 0
	_page_view.next_button.text = "next" if _page_index < _pages.size() - 1 else "exit"


func _set_popup_open(is_open: bool, is_pausing: bool = false) -> void:
	_is_open = is_open
	_pauses_while_open = is_open and is_pausing
	_apply_popup_state()


func _apply_popup_state() -> void:
	_box.visible = _is_open
	# else it would eat clicks for interact
	var can_click_zone: bool = _is_open or (_was_auto_opened and not _zones_inside.is_empty())
	visible = not _is_dialogue_running and _last_entered_zone != null and can_click_zone
	# first open pauses ∴ sanity waits while reading, later ones only stop player
	var should_pause: bool = _is_box_shown() and _pauses_while_open
	if should_pause != _is_pausing_game:
		_is_pausing_game = should_pause
		get_tree().paused = _is_pausing_game
	# held keys are polled ∴ taking key events alone doesnt stop walking
	if _player_input:
		_player_input.is_enabled = not _is_box_shown()


func _is_box_shown() -> bool:
	return visible and _box.visible


func _is_left_click(event: InputEvent) -> bool:
	var click: InputEventMouseButton = event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
