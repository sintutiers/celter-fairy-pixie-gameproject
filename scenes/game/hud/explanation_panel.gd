# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Popup of [ExplanationZone] player walked into: title + pages, see [method ExplanationZone.get_pages].
## Opens by itself only first [member auto_open_limit] walk ins /zone (saved) + only while
## Auto Explanations option is on, see [GameSettings]. After that [constant TOGGLE_ACTION] opens it.
## Looks like dialogue balloon (same theme variations). Next zone replaces it.
## Full text stays in journal (pause menu, [constant JOURNAL_ACTION]), see [JournalBook].
## While open game pauses + popup takes every key, like dialogue: left/right (arrows, A/D)
## + accept turn pages, [constant TOGGLE_ACTION]/cancel close, [constant JOURNAL_ACTION]
## closes + passes key on ∴ game_menu_controller.gd opens journal on this entry.
## Click on box/next turns page too, < back. [constant TOGGLE_ACTION]/left click outside
## box reopens last text while player is still in zone. Hidden during dialogue. HUD widget, works alone.
## Covers whole screen while open/player in zone ∴ click outside box reaches it,
## left click interact does ∅ then (interact key still works).
## @experimental: Placeholder look until art direction is decided.
class_name ExplanationPanel
extends Control

## Closes/reopens last zone text.
const TOGGLE_ACTION: StringName = &"explanation_toggle"
## Opens journal in pause menu, see game_menu_controller.gd.
const JOURNAL_ACTION: StringName = &"journal"

## Walk ins /zone that open popup by itself, later ones only w/ [constant TOGGLE_ACTION].
@export var auto_open_limit: int = 2

# last zone walked into, ∅ before first
var _zone: ExplanationZone
# zones player is in ∴ click outside reopens only while inside one
var _zones_inside: Array[ExplanationZone] = []
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0
var _is_open: bool = false
var _is_dialogue_running: bool = false
# tree pause is ours to undo, not pause menus
var _is_pausing_game: bool = false
# popup opened by itself for _zone this visit ∴ click outside may reopen it, else clicks stay interact
var _was_auto_opened: bool = false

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
	_hint_label.text = "left / right / enter: turn page   %s / esc: close   %s: memories" % [
		_get_key_text(TOGGLE_ACTION),
		_get_key_text(JOURNAL_ACTION),
	]


# only clicks outside box get here ∵ box stops mouse
func _gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		_set_open(not _box.visible)
		accept_event()


# click on text reads on, same as next button
func _on_box_gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		_continue()
		_box.accept_event()


# _input, not _unhandled_input ∴ open popup gets keys before pause menu + GUI focus
func _input(event: InputEvent) -> void:
	if not _is_box_shown() or event is InputEventMouse:
		return
	# console stays reachable for debugging
	if event.is_action(&"limbo_console_toggle"):
		return
	if event.is_action_pressed(JOURNAL_ACTION):
		# not handled ∴ menu controller sees it next + opens journal
		_set_open(false)
		return
	if event.is_action_pressed(TOGGLE_ACTION) or event.is_action_pressed(&"ui_cancel"):
		_set_open(false)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_accept"):
		_continue()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_show_page(_page_index - 1)
	# every other key too, nothing else reacts while popup is open
	get_viewport().set_input_as_handled()


# popup closed: reopen key
func _unhandled_input(event: InputEvent) -> void:
	if _zone and not _is_dialogue_running and event.is_action_pressed(TOGGLE_ACTION):
		_set_open(true)
		get_viewport().set_input_as_handled()


func _on_zone_player_entered(zone: ExplanationZone) -> void:
	_zones_inside.erase(zone)
	_zones_inside.append(zone)
	_zone = zone
	_title_label.text = ExplanationZone.get_title(zone.text)
	_pages = ExplanationZone.get_pages(zone.text)
	_show_page(0)
	_was_auto_opened = GameSettings.has_auto_explanations() and zone.get_auto_open_count() < auto_open_limit
	if _was_auto_opened:
		zone.add_auto_open()
	_set_open(_was_auto_opened)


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
	# 1 page = no page count, last button still closes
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
	var can_click_zone: bool = _is_open or (_was_auto_opened and not _zones_inside.is_empty())
	visible = not _is_dialogue_running and _zone != null and can_click_zone
	# open popup pauses ∴ keys dont walk + sanity waits while reading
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
