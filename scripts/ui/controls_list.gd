# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Key icons /action, one line each: maaack InputHint ∴ follows last used device + remaps at once.
## Line w/ keys of [HintZone] player stands in lights up until learned/player walks out.
class_name ControlsList
extends VBoxContainer

const INPUT_HINT_SCENE: PackedScene = preload("res://addons/maaacks_game_template/base/nodes/input_hint/input_hint.tscn")
const LINE_THEME_TYPE: StringName = &"HudLabel"

## Space separated input actions to what they do. Keys of several actions are joined: "WASD move".
## Same action string as [member HintZone.actions] ∴ that line lights up in its zone.
@export var actions: Dictionary[String, String] = {
	"move_up move_left move_down move_right": "move",
	"run": "run",
	"jump": "jump",
	"crouch": "crouch",
	"dash": "dash",
	"interact": "interact",
	"explanation_toggle": "hide text",
	"journal": "memories",
	"controls": "controls",
	"ui_cancel": "pause",
}
## Alpha of lines that are not lit.
@export_range(0.0, 1.0, 0.05) var dim_alpha: float = 0.6
## Off = lines stay dim, hint zones are ignored.
@export var highlights_hint_keys: bool = true
## Color of lit line. Only color changes ∴ other lines never move.
@export var highlight_color: Color = Color(1.0, 0.85, 0.55, 1.0)
@export var icon_size: Vector2 = Vector2(44, 44)
@export var icon_mapper: InputIconMapper

var _line_by_actions: Dictionary[String, HBoxContainer] = {}
var _highlighted_zone: HintZone


func _ready() -> void:
	if not icon_mapper:
		Log.error("%s: no icon_mapper, keys show as text" % name)
	for action_names: String in actions:
		var line: HBoxContainer = HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_key_hints(line, action_names, icon_mapper, icon_size)
		var label: Label = Label.new()
		label.theme_type_variation = LINE_THEME_TYPE
		label.text = actions[action_names]
		line.add_child(label)
		line.modulate.a = dim_alpha
		add_child(line)
		_line_by_actions[action_names] = line
	if not highlights_hint_keys:
		return
	for zone: HintZone in get_tree().get_nodes_in_group(HintZone.GROUP):
		zone.player_entered.connect(_on_hint_zone_entered)
		zone.player_exited.connect(_on_hint_zone_left)
		zone.learned.connect(_on_hint_zone_left)


## Adds 1 maaack InputHint /space separated action to row. Unknown action = error + left out.
## Headless = ∅ hints, see [method is_headless].
static func add_key_hints(row: Container, action_names: String, mapper: InputIconMapper, size: Vector2) -> void:
	if is_headless():
		return
	for action_name: String in action_names.split(" "):
		if not InputMap.has_action(action_name):
			Log.error("no input action '%s'" % action_name)
			continue
		var hint: Control = INPUT_HINT_SCENE.instantiate() as Control
		# set() ∵ input_hint.gd has no class_name to type hint with
		hint.set(&"action_name", action_name)
		hint.set(&"input_icon_mapper", mapper)
		hint.set(&"expand_mode", TextureRect.EXPAND_IGNORE_SIZE)
		hint.custom_minimum_size = size
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hint)


## Headless (CI, tests) has no keyboard layout ∴ maaack InputEventHelper.get_text errors on linux
## (keyboard_get_keycode_from_physical). Nobody sees keys there anyway.
static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Keyboard key of action_name as text. Headless = action name, see [method is_headless].
static func get_keyboard_key_text(action_name: String) -> String:
	if is_headless():
		return action_name
	var event: InputEvent = InputEventHelper.get_action_device_event(action_name, InputEventHelper.DEVICE_KEYBOARD)
	return InputEventHelper.get_text(event)


func _on_hint_zone_entered(zone: HintZone) -> void:
	if zone.is_done() or not _line_by_actions.has(zone.actions):
		return
	if _highlighted_zone:
		_set_line_highlighted(_line_by_actions[_highlighted_zone.actions], false)
	_highlighted_zone = zone
	_set_line_highlighted(_line_by_actions[zone.actions], true)


func _on_hint_zone_left(zone: HintZone) -> void:
	if zone != _highlighted_zone:
		return
	_set_line_highlighted(_line_by_actions[zone.actions], false)
	_highlighted_zone = null


func _set_line_highlighted(line: HBoxContainer, is_highlighted: bool) -> void:
	line.modulate = highlight_color if is_highlighted else Color(1.0, 1.0, 1.0, dim_alpha)
