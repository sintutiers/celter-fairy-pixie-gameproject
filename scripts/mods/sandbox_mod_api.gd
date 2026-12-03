# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Game side of [code]GameApi[/code] trait ([constant SandboxMods.API_TRAIT]), 1 /sandboxed mod.
## Signatures match trait exactly ∵ SgdModLoader refuses mod otherwise ∴ change both together.
## Only id + plain value methods of [ModApi], sandbox lets mod call nothing else.
class_name SandboxModApi
extends RefCounted

var _api: ModApi


func _init(mod_id: String) -> void:
	_api = ModApi.new(mod_id)


func patch(kind: String, id: String, values: Dictionary) -> bool:
	if not _is_plain(values):
		Log.error("%s: patch %s %s takes text, numbers + lists, no objects" % [_api.mod_id, kind, id])
		return false
	return _api.patch(StringName(kind), id, values)


func replace_scene(scene_id: String, with_scene_id: String) -> bool:
	return _api.replace_scene(scene_id, with_scene_id)


func get_capability_provider(capability: String) -> String:
	return _api.get_capability_provider(capability)


func get_config(key: String) -> Variant:
	return _api.get_config(key)


func write_log(text: String) -> void:
	_api.write_log(text)


# mod holds own node + this api, neither may end up in game content
static func _is_plain(value: Variant) -> bool:
	match typeof(value):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			return (value as Array).all(_is_plain)
		TYPE_DICTIONARY:
			return _is_plain((value as Dictionary).keys()) and _is_plain((value as Dictionary).values())
	return true
