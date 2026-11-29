# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Screen text of last [ExplanationZone] player walked into: title + pages, see
## [method ExplanationZone.get_pages]. Stays open after leaving zone, next zone replaces it.
## Click on box/next button turns page, on last page it closes ("continue").
## [constant TOGGLE_ACTION]/left click outside box closes it, again reopens last text.
## Hidden during dialogue. HUD widget, works alone.
## Covers whole screen while open/player in zone ∴ click outside box reaches it,
## left click interact does ∅ then (interact key still works).
## @experimental: Placeholder look until art direction is decided.
class_name ExplanationPanel
extends Control

## Closes/reopens last text.
const TOGGLE_ACTION: StringName = &"explanation_toggle"

# last zone walked into, ∅ before first
var _zone: ExplanationZone
# zones player is in ∴ click outside reopens only while inside one
var _zones_inside: Array[ExplanationZone] = []
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0
var _is_open: bool = false
var _is_dialogue_running: bool = false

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
	if not InputMap.has_action(TOGGLE_ACTION):
		Log.error("%s: no input action '%s', only click closes text" % [name, TOGGLE_ACTION])
		return
	var event: InputEvent = InputEventHelper.get_action_device_event(TOGGLE_ACTION, InputEventHelper.DEVICE_KEYBOARD)
	_hint_label.text = "click: read on   %s / click outside: close" % InputEventHelper.get_text(event)


# only clicks outside box get here ∵ box stops mouse
func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_set_open(not _is_open)
		accept_event()


# click on text reads on, same as next button
func _on_box_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_continue()
		_box.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _zone and event.is_action_pressed(TOGGLE_ACTION):
		_set_open(not _is_open)
		get_viewport().set_input_as_handled()


func _on_zone_player_entered(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_zones_inside.append(zone)
	_zone = zone
	_title_label.text = ExplanationZone.get_title(zone.text)
	_pages = ExplanationZone.get_pages(zone.text)
	_show_page(0)
	_set_open(true)


func _on_zone_player_exited(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_update_visibility()


func _on_dialogue_started(_resource: DialogueResource) -> void:
	_is_dialogue_running = true
	_update_visibility()


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	_is_dialogue_running = false
	_update_visibility()


# next page, last page closes
func _continue() -> void:
	if _page_index < _pages.size() - 1:
		_show_page(_page_index + 1)
	else:
		_set_open(false)


func _show_page(index: int) -> void:
	_page_index = clampi(index, 0, _pages.size() - 1)
	_text_label.text = _pages[_page_index]
	_page_label.text = "%d / %d" % [_page_index + 1, _pages.size()]
	# 1 page = no page count, continue still closes
	_previous_button.visible = _pages.size() > 1
	_page_label.visible = _pages.size() > 1
	_previous_button.disabled = _page_index == 0
	_next_button.text = "next" if _page_index < _pages.size() - 1 else "continue"


func _set_open(is_open: bool) -> void:
	_is_open = is_open
	_update_visibility()


func _update_visibility() -> void:
	_box.visible = _is_open
	# catches clicks only while they do something: close open box/reopen inside zone
	visible = _zone != null and not _is_dialogue_running and (_is_open or not _zones_inside.is_empty())
