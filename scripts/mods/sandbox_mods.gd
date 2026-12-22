# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Runs [member ModManifest.entry] of sandboxed mods through godot-sandbox SgdModLoader: own sandbox /mod
## w/ instruction + memory limits, only [SandboxModApi] reachable. Mod that faults/runs too long is stopped + logged, game goes on.
## Same phases as [ModMain], api comes once in mod_init.
## .sgd compiles at load through addons/godot_sandbox/gdscript.elf ∴ no custom export template needed.
class_name SandboxMods
extends RefCounted

const OBLIGATIONS_TRAIT: String = "res://scripts/mods/sdk/mod_contract.sgd"
const API_TRAIT: String = "res://scripts/mods/sdk/game_api.sgd"

static var _loader: Node
# held ∵ sandbox only keeps instance id. Has mod id = load tried
static var _apis: Dictionary[String, SandboxModApi] = {}


## Loads mod into its sandbox on first call.
static func call_phase(manifest: ModManifest, phase: StringName) -> void:
	var mod: Node = _get_or_load(manifest)
	if not mod or not mod.has_method(phase):
		return
	mod.call(phase)
	# now, not next frame ∴ mod_faulted error lands right after phase that caused it
	_loader.call(&"poll_faults")


static func _get_or_load(manifest: ModManifest) -> Node:
	if _apis.has(manifest.id):
		if not _loader or _loader.call(&"is_quarantined", manifest.id):
			return null
		return _loader.call(&"get_mod", manifest.id)
	_apis[manifest.id] = SandboxModApi.new(manifest.id)
	if not _loader and not _create_loader():
		Log.error("%s: sandboxed mod needs godot-sandbox addon, this build has none" % manifest.id)
		return null
	var limits: Dictionary = {}
	if manifest.config.has_section("limits"):
		for key: String in manifest.config.get_section_keys("limits"):
			limits[key] = manifest.config.get_value("limits", key)
	var mod_info: Dictionary = {
		"id": manifest.id, "dir": manifest.folder.trim_suffix("/"), "entry": manifest.entry,
		"version": manifest.version, "limits": limits,
	}
	var mod: Node = _loader.call(&"load", mod_info, _apis[manifest.id], _loader)
	# quarantined in mod_init = already logged by mod_faulted
	if not mod and not _loader.call(&"is_quarantined", manifest.id):
		Log.error("%s: sandbox refused mod: %s" % [manifest.id, _loader.call(&"get_last_error")])
	return mod


# through ClassDB ∴ game still parses w/o addon (web)
static func _create_loader() -> bool:
	if not ClassDB.class_exists(&"SgdModLoader"):
		return false
	ProjectSettings.set_setting("sandbox/mods/obligations_trait", OBLIGATIONS_TRAIT)
	ProjectSettings.set_setting("sandbox/mods/api_trait", API_TRAIT)
	_loader = ClassDB.instantiate(&"SgdModLoader")
	_loader.name = "SandboxMods"
	# loader only emits faults + refused calls, logs ∅ itself
	_loader.connect(&"mod_faulted", func(mod_id: String, reason: String, location: String) -> void:
		Log.error("%s: sandbox stopped mod at %s: %s" % [mod_id, location, reason]))
	_loader.connect(&"mod_refused", func(mod_id: String, method: String) -> void:
		Log.error("%s: called %s, mod may only call GameApi methods" % [mod_id, method]))
	# phases start in ModBoot._init ∴ ∅ tree yet
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_loader)
	return true
