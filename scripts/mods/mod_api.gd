# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## What mod code gets in [ModMain] phases, 1 /mod ∴ errors + conflicts name who did it.
## ⚠ Unstable: changes w/ game, no promise to modders.
## Sandboxed mods only reach plain value methods, through [SandboxModApi].
class_name ModApi
extends RefCounted

var mod_id: String


func _init(mod_id_: String) -> void:
	mod_id = mod_id_


## Like [code][patch <kind> <id>][/code] in mod.cfg, values = property > value.
## Scene id may end in /<node path>. False + error when value cant go on.
func patch(kind: StringName, id: String, values: Dictionary) -> bool:
	return ModLoader.patch_content(mod_id, kind, id, values)


## Placeholders of scene_id spawn with_scene_id instead. Patches of scene_id are not carried over ∵ other nodes.
func replace_scene(scene_id: String, with_scene_id: String) -> bool:
	return ModLoader.replace_scene(mod_id, scene_id, with_scene_id)


## E.g. own [SanityComponent] subclass on [code]"base:player", "SanityComponent"[/code].
## Script must extend current one of node ∴ callers keep working. Only reaches instances spawned through [ModLoader].
func replace_node_script(scene_id: String, node_path: String, script: Script) -> bool:
	return ModLoader.replace_node_script(mod_id, scene_id, node_path, script)


## Mod id, "" when ∅ loaded mod provides it.
func get_capability_provider(capability: String) -> String:
	return ModLoader.get_capability_provider(capability)


## Capability must be in [code]provides[/code] of mod.cfg. Last mod wins.
func provide_capability(capability: String, object: Object) -> bool:
	return ModLoader.provide_capability(mod_id, capability, object)


## Null until mod handed it out.
func get_capability(capability: String) -> Object:
	return ModLoader.get_capability(capability)


## on_changed(key: String, value: Variant), see [signal GameStateEvents.fact_changed].
func on_fact_changed(on_changed: Callable) -> void:
	GameState.events.fact_changed.connect(on_changed)


## Value player set in [ModsOptionsMenu], else default from mod.cfg.
func get_config(key: String) -> Variant:
	return GeneralMods.get_config_value(ModLoader.get_manifest(mod_id), key)


## Own channel, console [code]log mod_<id>[/code] flips it.
func write_log(...values: Array) -> void:
	var channel: StringName = ModLoader.get_log_channel(mod_id)
	# GameLog only has channels of mods loaded before it
	GameLog.channels.get_or_add(channel, true)
	GameLog.write.callv([channel] + values)
