# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## What mod code gets in [ModMain] phases, 1 /mod ∴ errors + conflicts name who did it.
## ⚠ Unstable: changes w/ game, no promise to modders.
## Sandboxed mods get only id + plain value methods, list = GameApi trait ([constant SandboxMods.API_TRAIT]),
## through [SandboxModApi]. Methods w/ objects/Callables (replace_node_script, capabilities, on_fact_changed) = code mods only.
class_name ModApi
extends RefCounted

## Mod this api belongs to.
var mod_id: String


func _init(mod_id_: String) -> void:
	mod_id = mod_id_


## Same as [code][patch <kind> <id>][/code] in mod.cfg: property > value.
## Scene id may end in /<node path>. False + error when a value cant go on.
func patch(kind: StringName, id: String, values: Dictionary) -> bool:
	return ModLoader.patch_content(mod_id, kind, id, values)


## Placeholders of scene_id spawn with_scene_id instead, both scene content ids.
## Patches of scene_id are not carried over ∵ other scene = other nodes.
func replace_scene(scene_id: String, with_scene_id: String) -> bool:
	return ModLoader.replace_scene(mod_id, scene_id, with_scene_id)


## Node at node_path in scene_id runs script instead, e.g. own [SanityComponent] subclass on
## [code]"base:player", "SanityComponent"[/code]. Script must extend nodes script ∴ callers keep working.
## Only for spawned/placeholder instances (they go through [ModLoader]).
func replace_node_script(scene_id: String, node_path: String, script: Script) -> bool:
	return ModLoader.replace_node_script(mod_id, scene_id, node_path, script)


## Mod id that provides capability/"" ([code]provides[/code] in mod.cfg).
func get_capability_provider(capability: String) -> String:
	return ModLoader.get_capability_provider(capability)


## Hands out object for capability this mod provides, see get_capability.
func provide_capability(capability: String, object: Object) -> bool:
	return ModLoader.provide_capability(mod_id, capability, object)


## Object some mod handed out for capability/null.
func get_capability(capability: String) -> Object:
	return ModLoader.get_capability(capability)


## on_changed(key: String, value: Variant) runs on every fact write, see [signal GameStateEvents.fact_changed].
func on_fact_changed(on_changed: Callable) -> void:
	GameState.events.fact_changed.connect(on_changed)


## Players value of setting key, default from [code][config][/code] in mod.cfg. Set in [ModsOptionsMenu].
func get_config(key: String) -> Variant:
	return GeneralMods.get_config_value(ModLoader.get_manifest(mod_id), key)


## GameLog line on own channel ([code]mod_<id>[/code]), console [code]log mod_<id>[/code] flips it.
func write_log(...values: Array) -> void:
	var channel: StringName = ModLoader.get_log_channel(mod_id)
	# GameLog only adds channels of mods loaded before it (tests + later loads come after)
	GameLog.channels.get_or_add(channel, true)
	GameLog.write.callv([channel] + values)
