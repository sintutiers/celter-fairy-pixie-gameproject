# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Keyboard key /action, one line each, read from [InputMap] ∴ remapped keys show.
## Read on ready: remap in options menu shows after level reload.
class_name ControlsLabel
extends Label

## Space separated input actions to what they do. Keys of several actions are joined: "WASD move".
@export var actions: Dictionary[String, String] = {
	"move_up move_left move_down move_right": "move",
	"run": "run",
	"jump": "jump",
	"crouch": "crouch",
	"dash": "dash",
	"interact": "interact",
	"explanation_toggle": "hide text",
	"journal": "memories",
	"ui_cancel": "pause",
}


func _ready() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for action_names: String in actions:
		lines.append("%s  %s" % [get_keys_text(action_names), actions[action_names]])
	text = "\n".join(lines)


## Keyboard keys of space separated action_names joined: "WASD". Unknown action = error + left out.
static func get_keys_text(action_names: String) -> String:
	var keys: PackedStringArray = PackedStringArray()
	for action_name: String in action_names.split(" "):
		if not InputMap.has_action(action_name):
			Log.error("no input action '%s'" % action_name)
			continue
		keys.append(get_keyboard_key_text(action_name))
	return "".join(keys)


## Keyboard key of action_name as text. Headless (CI, tests) has no keyboard layout to ask ∴ action name.
static func get_keyboard_key_text(action_name: String) -> String:
	if DisplayServer.get_name() == "headless":
		return action_name
	var event: InputEvent = InputEventHelper.get_action_device_event(action_name, InputEventHelper.DEVICE_KEYBOARD)
	return InputEventHelper.get_text(event)
