# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Text box for [ExplanationZone]s + journal, looks like dialogue balloon (same theme).
## Zone: walking in opens its title + pages, see [method ExplanationZone.get_pages].
## Next zone replaces it. [constant TOGGLE_ACTION]/left click outside box closes it,
## again reopens last zone text.
## Journal: [constant JOURNAL_ACTION] opens every zone text read so far, page by page,
## last page says [constant JOURNAL_END_TEXT].
## While box is open game pauses + box takes every key, like dialogue: left/right (arrows, A/D)
## + accept turn pages, cancel/key that opened it closes. Click on box/next turns page too, < back.
## Hidden during dialogue. HUD widget, works alone.
## Covers whole screen while open/player in zone ∴ click outside box reaches it,
## left click interact does ∅ then (interact key still works).
## @experimental: Placeholder look until art direction is decided.
class_name ExplanationPanel
extends Control

## Closes/reopens last zone text.
const TOGGLE_ACTION: StringName = &"explanation_toggle"
## Opens/closes journal.
const JOURNAL_ACTION: StringName = &"journal"
## Title of journal pages w/o entry: last page + ∅ journal.
const JOURNAL_TITLE: String = "JOURNAL"
## Text of last journal page.
const JOURNAL_END_TEXT: String = "end of journal"

# last zone walked into, ∅ before first
var _zone: ExplanationZone
# zones player is in ∴ click outside reopens only while inside one
var _zones_inside: Array[ExplanationZone] = []
# title + text /page, same index
var _page_titles: PackedStringArray = PackedStringArray()
var _page_texts: PackedStringArray = PackedStringArray()
var _page_index: int = 0
var _is_zone_open: bool = false
var _is_journal_open: bool = false
var _is_dialogue_running: bool = false
# tree pause is ours to undo, not pause menus
var _is_pausing_game: bool = false

@onready var _box: Control = %Box
@onready var _title_label: Label = %Title
@onready var _text_label: Label = %Text
@onready var _page_label: Label = %Page
@onready var _previous_button: Button = %Previous
@onready var _next_button: Button = %Next
@onready var _hint_label: Label = %Hint


func _ready() -> void:
	hide()
	for zone: ExplanationZone in get_tree().get_nodes_in_group(ExplanationZone.GROUP):
		zone.player_entered.connect(_on_zone_player_entered)
		zone.player_exited.connect(_on_zone_player_exited)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	_previous_button.pressed.connect(func() -> void: _show_page(_page_index - 1))
	_next_button.pressed.connect(_continue)
	_box.gui_input.connect(_on_box_gui_input)
	for action: StringName in [TOGGLE_ACTION, JOURNAL_ACTION]:
		if not InputMap.has_action(action):
			Log.error("%s: no input action '%s'" % [name, action])


# only clicks outside box get here ∵ box stops mouse
func _gui_input(event: InputEvent) -> void:
	if not _is_left_click(event):
		return
	if _box.visible:
		_close_box()
	else:
		_set_zone_open(true)
	accept_event()


# click on text reads on, same as next button
func _on_box_gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		_continue()
		_box.accept_event()


# _input, not _unhandled_input ∴ open box gets keys before pause menu + GUI focus
func _input(event: InputEvent) -> void:
	if not _is_box_shown() or event is InputEventMouse:
		return
	# console stays reachable for debugging
	if event.is_action(&"limbo_console_toggle"):
		return
	var close_action: StringName = JOURNAL_ACTION if _is_journal_open else TOGGLE_ACTION
	if event.is_action_pressed(close_action) or event.is_action_pressed(&"ui_cancel"):
		_close_box()
	elif event.is_action_pressed(JOURNAL_ACTION):
		_open_journal()
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_accept"):
		_continue()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_show_page(_page_index - 1)
	# every other key too, nothing else reacts while box is open
	get_viewport().set_input_as_handled()


# box closed: only opening keys
func _unhandled_input(event: InputEvent) -> void:
	if _is_dialogue_running:
		return
	if event.is_action_pressed(JOURNAL_ACTION):
		_open_journal()
	elif _zone and event.is_action_pressed(TOGGLE_ACTION):
		_set_zone_open(true)
	else:
		return
	get_viewport().set_input_as_handled()


func _on_zone_player_entered(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_zones_inside.append(zone)
	_zone = zone
	_show_zone_pages()
	_set_zone_open(true)


func _on_zone_player_exited(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_update_visibility()


func _on_dialogue_started(_resource: DialogueResource) -> void:
	_is_dialogue_running = true
	_update_visibility()


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	_is_dialogue_running = false
	_update_visibility()


func _show_zone_pages() -> void:
	_page_titles.clear()
	_page_texts.clear()
	for page: String in ExplanationZone.get_pages(_zone.text):
		_page_titles.append(ExplanationZone.get_title(_zone.text))
		_page_texts.append(page)
	_show_page(0)


func _open_journal() -> void:
	_is_journal_open = true
	_page_titles.clear()
	_page_texts.clear()
	var entries: Dictionary[String, String] = ExplanationZone.find_journal_entries(GameState.get_all_facts())
	for entry_text: String in entries.values():
		for page: String in ExplanationZone.get_pages(entry_text):
			_page_titles.append(ExplanationZone.get_title(entry_text))
			_page_texts.append(page)
	_page_titles.append(JOURNAL_TITLE)
	_page_texts.append("nothing written yet\n\n" + JOURNAL_END_TEXT if entries.is_empty() else JOURNAL_END_TEXT)
	_show_page(0)
	_update_visibility()


func _close_journal() -> void:
	_is_journal_open = false
	_is_zone_open = false
	if _zone:
		_show_zone_pages()
	_update_visibility()


# next page, last page closes
func _continue() -> void:
	if _page_index < _page_texts.size() - 1:
		_show_page(_page_index + 1)
	else:
		_close_box()


func _close_box() -> void:
	if _is_journal_open:
		_close_journal()
	else:
		_set_zone_open(false)


func _show_page(index: int) -> void:
	_page_index = clampi(index, 0, _page_texts.size() - 1)
	_title_label.text = _page_titles[_page_index]
	_text_label.text = _page_texts[_page_index]
	_page_label.text = "%d / %d" % [_page_index + 1, _page_texts.size()]
	# 1 page = no page count, last button still closes
	_previous_button.visible = _page_texts.size() > 1
	_page_label.visible = _page_texts.size() > 1
	_previous_button.disabled = _page_index == 0
	var is_last_page: bool = _page_index == _page_texts.size() - 1
	if not is_last_page:
		_next_button.text = "next"
	else:
		_next_button.text = "close" if _is_journal_open else "continue"
	var close_action: StringName = JOURNAL_ACTION if _is_journal_open else TOGGLE_ACTION
	_hint_label.text = "left / right / enter: turn page   %s / esc: close" % _get_key_text(close_action)


func _set_zone_open(is_open: bool) -> void:
	_is_zone_open = is_open
	_update_visibility()


func _update_visibility() -> void:
	_box.visible = _is_journal_open or _is_zone_open
	# catches clicks only while they do something: close open box/reopen inside zone
	var can_click_zone: bool = _zone != null and (_is_zone_open or not _zones_inside.is_empty())
	visible = not _is_dialogue_running and (_is_journal_open or can_click_zone)
	# open box pauses ∴ keys dont walk + sanity waits while reading
	if _is_box_shown() != _is_pausing_game:
		_is_pausing_game = _is_box_shown()
		get_tree().paused = _is_pausing_game


func _is_box_shown() -> bool:
	return visible and _box.visible


func _is_left_click(event: InputEvent) -> bool:
	var click: InputEventMouseButton = event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT


func _get_key_text(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	var event: InputEvent = InputEventHelper.get_action_device_event(action, InputEventHelper.DEVICE_KEYBOARD)
	return InputEventHelper.get_text(event)
