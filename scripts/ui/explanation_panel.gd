# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Popup of [ExplanationZone] player walked into: title + pages of its written text ([method Journal.get_written_text]), see [method Journal.get_pages].
## Zone decides if walk in opens it ([method ExplanationZone.register_walk_in]), after that
## TOGGLE_ACTION opens it. Panel only shows it + takes input.
## Looks like dialogue balloon (same theme variations). Next zone replaces it.
## Full text stays in journal (pause menu, JOURNAL_ACTION), see [JournalBook].
## While open popup takes every key, like dialogue: left/right (arrows, A/D)
## + accept turn pages, TOGGLE_ACTION/cancel close, JOURNAL_ACTION
## closes + passes key on ∴ game_menu_controller.gd opens journal on this entry.
## Click on box/next turns page too, < back. TOGGLE_ACTION/left click outside
## box reopens last text while player is still in zone. Hidden during dialogue. HUD widget, works alone.
## Covers whole screen while open/player in zone ∴ click outside box reaches it.
## Closed + thing in reach ([method InteractionComponent.find_nearest_interactable]): click passes on
## to interact instead of reopening.
## [constant ExplanationZone.WalkInOpen.PAUSING] pauses game, other opens let world run, player only stands
## (input off, see [member PlayerInputComponent.is_enabled]).
## @experimental: Placeholder look until art direction is decided.
class_name ExplanationPanel
extends Control

## Closes/reopens last zone text.
const TOGGLE_ACTION: StringName = &"explanation_toggle"
## Opens journal in pause menu, see game_menu_controller.gd.
const JOURNAL_ACTION: StringName = &"journal"

var _last_entered_zone: ExplanationZone
# zones player is in ∴ click outside reopens only while inside one
var _zones_inside: Array[ExplanationZone] = []
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0
var _is_open: bool = false
var _is_dialogue_running: bool = false
# tree pause is ours to undo, not pause menus
var _is_pausing_game: bool = false
# popup opened by itself for _last_entered_zone this visit ∴ click outside may reopen it, else clicks stay interact
var _was_auto_opened: bool = false
var _pauses_while_open: bool = false
# ∅ = no 3D player ∴ clicks never pass on to interact
var _interaction: InteractionComponent
# ∅ = no 3D player ∴ nothing to stop while unpaused popup is open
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
	# text passes clicks to box, see _on_box_gui_input
	_page_view.text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_view.previous_button.pressed.connect(func() -> void: _show_page(_page_index - 1))
	_page_view.next_button.pressed.connect(_show_next_page_or_close)
	_box.gui_input.connect(_on_box_gui_input)
	_interaction = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	_player_input = Component.find_local_player_component(get_tree(), PlayerInputComponent) as PlayerInputComponent
	for action: StringName in [TOGGLE_ACTION, JOURNAL_ACTION]:
		if not InputMap.has_action(action):
			Log.error("%s: no input action '%s'" % [name, action])


# only clicks outside box get here ∵ box stops mouse
func _gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		# not accepted + mouse_filter pass ∴ player input gets it in _unhandled_input
		if not _box.visible and _interaction and _interaction.find_nearest_interactable():
			return
		_set_popup_open(not _box.visible)
		accept_event()


# click on text reads on, same as next button
func _on_box_gui_input(event: InputEvent) -> void:
	if _is_left_click(event):
		_show_next_page_or_close()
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
		_set_popup_open(false)
		return
	if event.is_action_pressed(TOGGLE_ACTION) or event.is_action_pressed(&"ui_cancel"):
		_set_popup_open(false)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_accept"):
		_show_next_page_or_close()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_show_page(_page_index - 1)
	# every other key too, nothing else reacts while popup is open
	get_viewport().set_input_as_handled()


# open popup takes keys in _input ∴ only closed popup gets here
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
	# 1 page = no page count, last button still closes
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
	# catches clicks only while they do something: close open box/reopen inside zone
	var can_click_zone: bool = _is_open or (_was_auto_opened and not _zones_inside.is_empty())
	visible = not _is_dialogue_running and _last_entered_zone != null and can_click_zone
	# first open pauses ∴ sanity waits while reading, later ones only stop player
	var should_pause: bool = _is_box_shown() and _pauses_while_open
	if should_pause != _is_pausing_game:
		_is_pausing_game = should_pause
		get_tree().paused = _is_pausing_game
	# held keys are polled ∴ popup taking key events alone doesnt stop walking
	if _player_input:
		_player_input.is_enabled = not _is_box_shown()


func _is_box_shown() -> bool:
	return visible and _box.visible


func _is_left_click(event: InputEvent) -> bool:
	var click: InputEventMouseButton = event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
