# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## 2 game actions on 1 key = one of them silently never runs.
extends GutTest

# overlap game actions on purpose ∵ only used in menus/console
const SKIPPED_PREFIXES: PackedStringArray = ["ui_", "limbo_"]


#region Tests
func test_game_actions_never_share_key() -> void:
	var action_by_key: Dictionary[Key, String] = {}
	for property: Dictionary in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		var action: String = setting.trim_prefix("input/")
		if action == setting or _is_skipped(action):
			continue
		for event: InputEvent in ProjectSettings.get_setting(setting)["events"]:
			var key_event: InputEventKey = event as InputEventKey
			if not key_event:
				continue
			var key: Key = key_event.physical_keycode if key_event.physical_keycode else key_event.keycode
			assert_false(action_by_key.has(key), "%s: %s + %s" % [OS.get_keycode_string(key), action, action_by_key.get(key, "")])
			action_by_key[key] = action
	assert_true(action_by_key.has(KEY_E), "reads keys at all")
#endregion


#region Helpers
func _is_skipped(action: String) -> bool:
	for prefix: String in SKIPPED_PREFIXES:
		if action.begins_with(prefix):
			return true
	return false
#endregion
