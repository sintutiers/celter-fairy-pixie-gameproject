# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Loads mods + holds content they register. Core mods = folders in CORE_MODS_DIR, loaded
## once on first content lookup. Engine core reaches mod content only through here (content ids),
## never by mod path, see test_engine_core_never_points_at_mods.
## Content id = [code]"<mod id>:<name>"[/code], name = .tres/.tscn file name in the mods CONTENT_FOLDERS.
## Bare name = DEFAULT_NAMESPACE ∴ dialogue keeps [code]add_item("bread")[/code] for base game.
## Load order: dependencies first, then mod id. Phases, each done by every mod before next:
## register (content folders + [method ModMain.register]) > [code][new][/code] + [code][spawn][/code] sections > patch ([code][patch][/code] sections +
## [method ModMain.patch] + [code][asset][/code] swaps) > final ([method ModMain.final]).
## Enabled general mods ([GeneralMods]) load in same batch as core mods ∴ they can replace them.
## Conflicts: core vs core = error, rest = warning.
# tool ∵ Journal + ExplanationZone (tool) find journal folder through it in editor inspector
@tool
class_name ModLoader
extends RefCounted

const MODS_DIR: String = "res://mods/"
const CORE_MODS_DIR: String = "res://mods/core/"
## Mod id of base game content, used for bare names.
const DEFAULT_NAMESPACE: String = "base"
## Content kind > folder in mod. Every .tres/.tscn there is registered as [code]<mod id>:<file name>[/code].
const CONTENT_FOLDERS: Dictionary[StringName, String] = {
	&"item": "items", &"quest": "quests", &"scene": "entities", &"profile": "profiles", &"level": "levels",
}
## Kind of level scenes, order comes from [CampaignProfile].
const LEVEL_KIND: StringName = &"level"
## Kind of [Profile]s, resolved (based_on, user tuning, check_values) after patch phase.
const PROFILE_KIND: StringName = &"profile"
## Kinds whose resources extend [Profile] ∴ based_on works: new item/quest from existing one.
const INHERITING_KINDS: Array[StringName] = [&"profile", &"item", &"quest"]
## Players own tuning: [code][patch profile <id>][/code] sections only, applied after every mod ∴ wins.
## [code]profile dump[/code] writes every current value commented out to USER_TUNING_DEFAULTS_FILE.
const USER_TUNING_FILE: String = "user://tuning.cfg"
const USER_TUNING_DEFAULTS_FILE: String = "user://tuning_defaults.cfg"
## Mod id of user tuning file + console tweaks, last layer ∴ never reported as conflict.
const USER_LAYER_ID: String = "user"
## Path of level to load for path/uid level manager has (saved/door/campaign): mod that replaced
## its level wins. Level of no mod = path itself.
static func get_level_path(level_path: String) -> String:
	var path: String = ResourceUID.ensure_path(level_path)
	var level_id: String = get_content_id(path)
	if level_id == "":
		return path
	var active_path: String = get_content_path(LEVEL_KIND, level_id)
	if active_path == "":
		Log.error("no loaded mod has level %s, loading %s anyway" % [level_id, path])
		return path
	return active_path


## Kind of entity scenes, patched per instance by apply_scene_patches, not on cached resource.
const SCENE_KIND: StringName = &"scene"
## Capabilities some loaded mod must provide, else game cant run. Replaceable (other mod provides it), not removable.
const REQUIRED_CAPABILITIES: Array[String] = ["player"]
## Project theme loads before any autoload ∴ asset swaps of its fonts/images refresh it after.
const PROJECT_THEME_SETTING: String = "gui/theme/custom"

static var _mods: Dictionary[String, ModManifest] = {}
static var _mod_scripts: Dictionary[String, ModMain] = {}
# kind > content id > path
static var _content_paths: Dictionary[StringName, Dictionary] = {}
static var _content_ids_by_path: Dictionary[String, String] = {}
# "<kind> <id>.<property>" > mod id that patched it, for conflicts
static var _patched_by: Dictionary[String, String] = {}
# patches live on cached resource, cache drops it when ∅ holds it ∴ held here
static var _patched_resources: Array[Resource] = []
# scene id > [{node, property, value}] ∵ PackedScene has ∅ fields to set, applied on each instance
static var _scene_patches: Dictionary[String, Array] = {}
# scene id > [scene id that replaces it, mod id that did it]
static var _scene_replacements: Dictionary[String, PackedStringArray] = {}
# scene id > node path > [script, mod id] that replaces script of that node, see replace_node_script
static var _script_replacements: Dictionary[String, Dictionary] = {}
# level id > [{mod, name, scene, parent, values}] from [spawn] sections, see spawn_level_additions
static var _level_spawns: Dictionary[String, Array] = {}
# profile w/ based_on > fields it still takes from parent, own patch/tuning of field drops it
static var _inherited_fields: Dictionary[Profile, Array] = {}
static var _is_loaded: bool = false
static var _is_started: bool = false
static var _is_project_theme_swapped: bool = false
static var _is_watching_editor_files: bool = false


## Id w/ DEFAULT_NAMESPACE added when it has none: "bread" > "base:bread".
static func get_full_content_id(id: String) -> String:
	return id if ":" in id else "%s:%s" % [DEFAULT_NAMESPACE, id]


## Path of content w/ kind (CONTENT_FOLDERS key) + id/"" when ∅ registered it.
static func get_content_path(kind: StringName, id: String) -> String:
	_ensure_core_mods_loaded()
	return _content_paths.get(kind, {}).get(get_full_content_id(id), "")


## Every registered id of kind, in load order.
static func get_content_ids(kind: StringName) -> Array[String]:
	_ensure_core_mods_loaded()
	var ids: Array[String] = []
	ids.assign(_content_paths.get(kind, {}).keys())
	return ids


## Content id of resource at path/"" when it is not content. File in content folder of mod that is
## not loaded (off/replaced) still gives its id ∴ [PlaceholderResolver] finds replacement/skips it.
static func get_content_id(path: String) -> String:
	_ensure_core_mods_loaded()
	if _content_ids_by_path.has(path):
		return _content_ids_by_path[path]
	# res://mods/<namespace>/<id>/<content folder>/<name>.tscn
	var parts: PackedStringArray = path.trim_prefix(MODS_DIR).split("/")
	if not path.begins_with(MODS_DIR) or parts.size() != 4 or parts[2] not in CONTENT_FOLDERS.values():
		return ""
	return "%s:%s" % [parts[1], parts[3].get_basename()]


## Scene id that spawns for scene_id: replacement of a mod (see replace_scene)/scene_id itself.
static func get_active_scene_id(scene_id: String) -> String:
	_ensure_core_mods_loaded()
	var full_id: String = get_full_content_id(scene_id)
	return _scene_replacements[full_id][0] if _scene_replacements.has(full_id) else full_id


## Fresh instance of scene id as mods want it: active scene (replace_scene), node scripts swapped,
## scene patches set. Null + error when ∅ loaded mod has it. For code that spawns content at runtime.
static func instantiate_scene(scene_id: String) -> Node:
	var active_id: String = get_active_scene_id(scene_id)
	var path: String = get_content_path(SCENE_KIND, active_id)
	if path == "":
		Log.error("no loaded mod has scene %s" % active_id)
		return null
	var instance: Node = (load(path) as PackedScene).instantiate()
	apply_scene_scripts(active_id, instance)
	apply_scene_patches(active_id, instance)
	return instance


## Swaps node scripts of fresh instance (not in tree yet) like mods asked, see replace_node_script.
## Values node had keep when new script has same field. Call before level edits + apply_scene_patches.
static func apply_scene_scripts(scene_id: String, instance: Node) -> void:
	_ensure_core_mods_loaded()
	var replacements: Dictionary = _script_replacements.get(get_full_content_id(scene_id), {})
	for node_path: String in replacements:
		var node: Node = instance.get_node_or_null(node_path)
		if not node:
			Log.error("%s: node %s w/ replaced script is gone" % [scene_id, node_path])
			continue
		# set_script resets fields ∴ copied over
		var kept: Dictionary = {}
		for property: Dictionary in node.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["usage"] & PROPERTY_USAGE_STORAGE:
				kept[property["name"]] = node.get(property["name"])
		node.set_script(replacements[node_path][0])
		for field: String in kept:
			if field in node:
				node.set(field, kept[field])


## Sets [code][patch scene <id>/<node path>][/code] values on fresh instance of scene id.
## [PlaceholderResolver] calls it ∴ only placeholder instances get scene patches.
static func apply_scene_patches(scene_id: String, instance: Node) -> void:
	_ensure_core_mods_loaded()
	for patch: Dictionary in _scene_patches.get(get_full_content_id(scene_id), []):
		var node: Node = instance.get_node_or_null(patch["node"])
		if node:
			node.set(patch["property"], patch["value"])
		else:
			Log.error("%s: patched node %s is gone" % [scene_id, patch["node"]])


## Puts [code][spawn <level id> <node name>][/code] things of mods into fresh level (not in tree
## yet). Level calls it after resolving its placeholders.
static func spawn_level_additions(level: Node) -> void:
	_ensure_core_mods_loaded()
	for spawn: Dictionary in _level_spawns.get(get_content_id(level.scene_file_path), []):
		var parent: Node = level.get_node_or_null(spawn["parent"])
		if not parent:
			Log.error("%s: spawn %s needs node %s in level" % [spawn["mod"], spawn["name"], spawn["parent"]])
			continue
		var instance: Node = instantiate_scene(spawn["scene"])
		if not instance:
			continue
		instance.name = spawn["name"]
		for property: String in spawn["values"]:
			instance.set(property, spawn["values"][property])
		parent.add_child(instance)
		instance.owner = level


## Loaded mods as sorted "id@version" list ([code]a@1.0.0,b@0.2.0[/code]), [code]Net[/code] compares it w/ other players.
static func get_mod_list_key() -> String:
	var mods: PackedStringArray = []
	for manifest: ModManifest in get_loaded_mods():
		mods.append("%s@%s" % [manifest.id, manifest.version])
	mods.sort()
	return ",".join(mods)


## Loaded mod w/ id/null.
static func get_manifest(mod_id: String) -> ModManifest:
	_ensure_core_mods_loaded()
	return _mods.get(mod_id)


## True for loaded mod inside game (not from player).
static func is_core_mod(mod_id: String) -> bool:
	var manifest: ModManifest = get_manifest(mod_id)
	return manifest != null and not manifest.is_general


## GameLog channel of mod, see [method ModApi.write_log].
static func get_log_channel(mod_id: String) -> StringName:
	return StringName("mod_" + mod_id)


## Loads every mod now if not done yet. [code]ModBoot[/code] (first autoload) calls it ∴ asset swaps
## happen before menu, music + theme load anything.
static func load_mods() -> void:
	_ensure_core_mods_loaded()


## Every loaded mod, in load order.
static func get_loaded_mods() -> Array[ModManifest]:
	_ensure_core_mods_loaded()
	var loaded: Array[ModManifest] = []
	loaded.assign(_mods.values())
	return loaded


## Folder of loaded mod w/ id, ends w/ "/". "" + error when ∅ loaded it.
static func get_mod_folder(mod_id: String) -> String:
	_ensure_core_mods_loaded()
	if not _mods.has(mod_id):
		Log.error("no loaded mod '%s'" % mod_id)
		return ""
	return _mods[mod_id].folder


## Loads mods in folders ([code].../<namespace>/<id>/[/code]) after core mods: checks mod.cfg,
## dependencies, capabilities + replaces, then runs phases. Returns false + pushes error when one is skipped.
## Tests + later general mods call it, core mods load through it on first lookup.
static func load_mod_folders(folder_paths: PackedStringArray) -> bool:
	_ensure_core_mods_loaded()
	return _load_manifests(folder_paths)


## Sets values (property > value) on content, see [method ModApi.patch]. False + error when one cant go on.
static func patch_content(mod_id: String, kind: StringName, id: String, values: Dictionary) -> bool:
	var label: String = "%s %s" % [kind, id]
	if not CONTENT_FOLDERS.has(kind):
		Log.error("%s: patch of unknown kind %s, kinds: %s" % [mod_id, kind, CONTENT_FOLDERS.keys()])
		return false
	# scene id may end in /<node path>: "base:wisp/Presence"
	var id_and_node: PackedStringArray = id.split("/", true, 1) if kind == SCENE_KIND else PackedStringArray([id])
	var full_id: String = get_full_content_id(id_and_node[0])
	var path: String = _content_paths[kind].get(full_id, "")
	if path == "":
		Log.error("%s: patches unknown %s" % [mod_id, label])
		return false
	if kind == SCENE_KIND:
		return _store_scene_patch(mod_id, label, path, full_id, id_and_node[1] if id_and_node.size() > 1 else ".", values)
	var resource: Resource = load(path)
	var is_patched: bool = true
	for property: String in values:
		is_patched = _patch_property(mod_id, label, resource, property, values[property]) and is_patched
	if resource not in _patched_resources:
		_patched_resources.append(resource)
	return is_patched


## Placeholders of scene_id spawn with_scene_id instead, see [method ModApi.replace_scene].
static func replace_scene(mod_id: String, scene_id: String, with_scene_id: String) -> bool:
	var full_id: String = get_full_content_id(scene_id)
	var full_with_id: String = get_full_content_id(with_scene_id)
	for checked_id: String in [full_id, full_with_id]:
		if not _content_paths[SCENE_KIND].has(checked_id):
			Log.error("%s: replace_scene w/ unknown scene %s" % [mod_id, checked_id])
			return false
	if _scene_replacements.has(full_id):
		_report_conflict(_scene_replacements[full_id][1], mod_id, "replace scene " + full_id)
	_scene_replacements[full_id] = PackedStringArray([full_with_id, mod_id])
	return true


## Node at node_path in scene_id gets script instead, see [method ModApi.replace_node_script].
## Script must extend scene node script (or its class when it has none) ∴ every caller of old one still works.
static func replace_node_script(mod_id: String, scene_id: String, node_path: String, script: Script) -> bool:
	var full_id: String = get_full_content_id(scene_id)
	var path: String = get_content_path(SCENE_KIND, full_id)
	if path == "" or not script:
		Log.error("%s: replace_node_script w/ unknown scene %s/no script" % [mod_id, full_id])
		return false
	var instance: Node = (load(path) as PackedScene).instantiate()
	var node: Node = instance.get_node_or_null(node_path)
	var is_compatible: bool = node != null and _script_extends(script, node)
	instance.free()
	if not is_compatible:
		Log.error("%s: %s/%s missing or %s does not extend its script/class" % [mod_id, full_id, node_path, script.resource_path])
		return false
	if not _script_replacements.has(full_id):
		_script_replacements[full_id] = {}
	if _script_replacements[full_id].has(node_path):
		_report_conflict(_script_replacements[full_id][node_path][1], mod_id, "replace script of %s/%s" % [full_id, node_path])
	_script_replacements[full_id][node_path] = [script, mod_id]
	return true


## Mod id of loaded mod that provides capability ([code]provides[/code] in mod.cfg)/"".
static func get_capability_provider(capability: String) -> String:
	_ensure_core_mods_loaded()
	for manifest: ModManifest in _mods.values():
		if capability in manifest.provides:
			return manifest.id
	return ""


## Object a mod handed out for capability (see provide_capability)/null.
static func get_capability(capability: String) -> Object:
	_ensure_core_mods_loaded()
	return Engine.get_singleton(capability) if Engine.has_singleton(capability) else null


## Hands out object for capability mod provides, others get it w/ get_capability. Last one wins.
static func provide_capability(mod_id: String, capability: String, object: Object) -> bool:
	var manifest: ModManifest = get_manifest(mod_id)
	if not manifest or capability not in manifest.provides:
		Log.error("%s: provides %s only when its mod.cfg [load] provides lists it" % [mod_id, capability])
		return false
	# Engine singleton registry ∴ ∅ own one. Capability names are lowercase, engine ones PascalCase
	if Engine.has_singleton(capability):
		Engine.unregister_singleton(capability)
	Engine.register_singleton(capability, object)
	return true


static func _script_extends(script: Script, node: Node) -> bool:
	var node_script: Script = node.get_script()
	if not node_script:
		return ClassDB.is_parent_class(node.get_class(), script.get_instance_base_type()) or node.get_class() == script.get_instance_base_type()
	var base: Script = script
	while base:
		if base == node_script:
			return true
		base = base.get_base_script()
	return false


static func _ensure_core_mods_loaded() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	_watch_editor_files()
	var manifests: Array[ModManifest] = []
	# list_directory ∵ DirAccess lists PCK contents in export
	for entry: String in ResourceLoader.list_directory(CORE_MODS_DIR):
		var manifest: ModManifest = ModManifest.load_from_folder(CORE_MODS_DIR + entry) if entry.ends_with("/") else null
		if manifest:
			manifests.append(manifest)
	# 1 batch w/ core ∴ mod of player can replace core mod (total conversion).
	# GeneralMods is no tool script ∴ not touched in editor
	if not Engine.is_editor_hint():
		manifests.append_array(GeneralMods.get_enabled_mods())
	_load_manifest_list(manifests)
	for capability: String in REQUIRED_CAPABILITIES:
		if get_capability_provider(capability) == "":
			Log.error("∅ loaded mod provides %s, game cant run w/o it" % capability)


# editor keeps static vars all session ∴ new/renamed content would stay unknown until restart.
# EditorInterface through Engine ∵ class does not exist in exported game
static func _watch_editor_files() -> void:
	if not Engine.is_editor_hint() or _is_watching_editor_files or not Engine.has_singleton(&"EditorInterface"):
		return
	_is_watching_editor_files = true
	var file_system: Object = Engine.get_singleton(&"EditorInterface").call(&"get_resource_filesystem")
	file_system.connect(&"filesystem_changed", func() -> void: forget_loaded_mods())


## Drops loaded mods + resources held for them, next lookup loads again. Patches stay ∴ editor + exit only
## (ModBoot, else static vars hold resources past engine cleanup = leak error).
static func forget_loaded_mods() -> void:
	_is_loaded = false
	for state: Variant in [_mods, _mod_scripts, _content_paths, _content_ids_by_path, _patched_by, _patched_resources,
			_scene_patches, _scene_replacements, _script_replacements, _inherited_fields, _level_spawns]:
		state.clear()


static func _load_manifests(folder_paths: PackedStringArray) -> bool:
	var manifests: Array[ModManifest] = []
	var is_all_loaded: bool = true
	for folder_path: String in folder_paths:
		var manifest: ModManifest = ModManifest.load_from_folder(folder_path)
		if manifest:
			manifests.append(manifest)
		else:
			is_all_loaded = false
	return _load_manifest_list(manifests) and is_all_loaded


static func _load_manifest_list(manifests: Array[ModManifest]) -> bool:
	var ordered: Array[ModManifest] = _sort_by_dependencies(_drop_replaced_mods(manifests))
	# others may need the dropped mod ∴ again until ∅ drops
	var previous_size: int = -1
	while ordered.size() != previous_size:
		previous_size = ordered.size()
		ordered = _sort_by_dependencies(_drop_mods_missing_capabilities(ordered))
	for manifest: ModManifest in ordered:
		_register_mod(manifest)
		_call_mod_script(manifest, &"register")
	# after every register ∴ based_on/scene can be content of any loaded mod
	for manifest: ModManifest in ordered:
		_add_new_content(manifest)
		_add_level_spawns(manifest)
	for manifest: ModManifest in ordered:
		_apply_mod_patches(manifest)
		_apply_mod_assets(manifest)
		_call_mod_script(manifest, &"patch")
	_refresh_project_theme()
	_resolve_profiles()
	for manifest: ModManifest in ordered:
		_call_mod_script(manifest, &"final")
	# loaded after start (load_mod_folders) ∴ started right away
	if _is_started:
		for manifest: ModManifest in ordered:
			_call_mod_script(manifest, &"started")
	return ordered.size() == manifests.size()


## Runs [method ModMain.started] of every loaded mod in load order, once. [ModBoot] calls it.
static func start_mods() -> void:
	if _is_started:
		return
	_is_started = true
	# insertion order = load order
	for mod_id: String in _mods:
		_call_mod_script(_mods[mod_id], &"started")


## Sets field of profile w/ id, see console [code]profile[/code]. Emits [signal Resource.changed]
## ∴ users that cache values can reread. False + error when field/type is wrong.
static func set_profile_value(id: String, property: String, value: Variant) -> bool:
	return patch_content(USER_LAYER_ID, PROFILE_KIND, id, { property: value })


## Writes [code][patch profile <id>][/code] w/ every field of every profile, commented out, to path.
## Uncomment + change lines, save as USER_TUNING_FILE ∴ like a dotfile w/ all defaults listed.
static func write_profile_values(path: String, is_commented: bool) -> bool:
	_ensure_core_mods_loaded()
	var lines: PackedStringArray = PackedStringArray(["; every profile value, file: %s" % path])
	for id: String in get_content_ids(PROFILE_KIND):
		var profile: Profile = load(get_content_path(PROFILE_KIND, id)) as Profile
		lines.append("\n[%s%s %s]" % [ModManifest.PATCH_SECTION_PREFIX, PROFILE_KIND, id])
		for property: Dictionary in profile.get_property_list():
			# objects (sounds, textures) cant go in tuning file, see ModManifest.FORBIDDEN_GENERAL_TEXT
			var is_plain_value: bool = typeof(profile.get(property["name"])) != TYPE_OBJECT
			if is_plain_value and property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["usage"] & PROPERTY_USAGE_STORAGE:
				lines.append("%s%s = %s" % ["; " if is_commented else "", property["name"], var_to_str(profile.get(property["name"]))])
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		Log.error("could not write %s" % path)
		return false
	file.store_string("\n".join(lines) + "\n")
	return true


# after patches: based_on reads patched parents, user tuning comes last ∴ wins, then every profile checks itself
static func _resolve_profiles() -> void:
	if Engine.is_editor_hint():
		return
	for kind: StringName in INHERITING_KINDS:
		for id: String in get_content_ids(kind):
			var profile: Profile = load(get_content_path(kind, id)) as Profile
			if not profile:
				Log.error("%s %s is no Profile" % [kind, id])
				continue
			if profile not in _patched_resources:
				_patched_resources.append(profile)
		for id: String in get_content_ids(kind):
			_inherit_profile_values(kind, id, PackedStringArray())
	_apply_user_tuning()
	for id: String in get_content_ids(PROFILE_KIND):
		(load(get_content_path(PROFILE_KIND, id)) as Profile).check_values()


# parent first ∴ chain a > b > c reads resolved values. chain = ids on the way, catches loops
static func _inherit_profile_values(kind: StringName, id: String, chain: PackedStringArray) -> void:
	var profile: Profile = load(get_content_path(kind, id)) as Profile
	if not profile or profile.based_on == "" or _inherited_fields.has(profile):
		return
	if id in chain:
		Log.error("%s: based_on loops through %s" % [id, chain])
		return
	var parent_id: String = get_full_content_id(profile.based_on)
	var parent_path: String = get_content_path(kind, parent_id)
	var parent: Profile = load(parent_path) as Profile if parent_path != "" else null
	if not parent or not is_instance_of(profile, parent.get_script()):
		Log.error("%s: based_on %s is no loaded profile of same type" % [id, profile.based_on])
		return
	_inherit_profile_values(kind, parent_id, chain + PackedStringArray([id]))
	# fresh instance ∵ Script.get_property_default_value = null outside editor builds
	var defaults: Profile = (profile.get_script() as GDScript).new()
	var fields: Array[String] = []
	for property: Dictionary in profile.get_property_list():
		var name: String = property["name"]
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE or name == "based_on":
			continue
		if profile.get(name) == defaults.get(name):
			fields.append(name)
	_inherited_fields[profile] = fields
	_copy_inherited_values(profile, parent)
	# patch/console/tuning on parent emits changed ∴ variants follow, their own changed reaches their variants.
	# 1 connection /parent ∵ connect ignores bound args. bound to ids ∵ callable holding parent = parent holds itself = leak
	if not parent.changed.is_connected(_on_inherited_parent_changed):
		parent.changed.connect(_on_inherited_parent_changed.bind(kind, parent_id))


static func _on_inherited_parent_changed(kind: StringName, parent_id: String) -> void:
	var parent: Profile = load(get_content_path(kind, parent_id)) as Profile
	# same id may be item + quest ∴ type must match too, like when based_on was resolved
	for profile: Profile in _inherited_fields:
		if get_full_content_id(profile.based_on) == parent_id and is_instance_of(profile, parent.get_script()):
			_copy_inherited_values(profile, parent)


static func _copy_inherited_values(profile: Profile, parent: Profile) -> void:
	for field: String in _inherited_fields[profile]:
		profile.set(field, parent.get(field))
	profile.emit_changed()


static func _apply_user_tuning() -> void:
	if not FileAccess.file_exists(USER_TUNING_FILE):
		return
	# same checks as mod of player ∴ file cant build objects/load scripts
	var manifest: ModManifest = ModManifest.load_from_text(
		"[mod]\nnamespace=\"%s\"\nid=\"%s\"\nversion=\"1.0.0\"\n" % [USER_LAYER_ID, USER_LAYER_ID] + FileAccess.get_file_as_string(USER_TUNING_FILE),
		"user://%s/%s" % [USER_LAYER_ID, USER_LAYER_ID], true,
	)
	if not manifest:
		Log.error("%s skipped, see error above" % USER_TUNING_FILE)
		return
	_apply_mod_patches(manifest)


# replaced mod is only skipped: replacer takes its place in dependencies, see _check_mod
static func _drop_replaced_mods(manifests: Array[ModManifest]) -> Array[ModManifest]:
	var replaced_by: Dictionary[String, String] = {}
	for manifest: ModManifest in manifests:
		for replaced: String in manifest.replaces:
			replaced_by[replaced] = manifest.id
	var kept: Array[ModManifest] = []
	for manifest: ModManifest in manifests:
		if replaced_by.has(manifest.id):
			Log.info("mod %s skipped: replaced by %s" % [manifest.id, replaced_by[manifest.id]])
		else:
			kept.append(manifest)
	return kept


# dependencies first, mod id breaks ties ∴ same order on every machine
static func _sort_by_dependencies(manifests: Array[ModManifest]) -> Array[ModManifest]:
	var pending: Array[ModManifest] = manifests.duplicate()
	pending.sort_custom(func(a: ModManifest, b: ModManifest) -> bool: return a.id < b.id)
	var ordered: Array[ModManifest] = []
	# mod id/replaced mod id > mod that answers to it
	var placed: Dictionary[String, ModManifest] = {}
	placed.assign(_mods)
	var progressed: bool = true
	while progressed and not pending.is_empty():
		progressed = false
		for manifest: ModManifest in pending.duplicate():
			if manifest.dependency_ids.all(func(dependency: String) -> bool: return placed.has(dependency)):
				if _check_mod(manifest, placed):
					ordered.append(manifest)
					placed[manifest.id] = manifest
					for replaced: String in manifest.replaces:
						placed[replaced] = manifest
				pending.erase(manifest)
				progressed = true
	for manifest: ModManifest in pending:
		Log.error("mod %s skipped: missing/circular dependency in %s" % [manifest.id, manifest.dependency_ids])
	return ordered


# placed = mods loaded/ordered before this one
static func _check_mod(manifest: ModManifest, placed: Dictionary[String, ModManifest]) -> bool:
	if placed.has(manifest.id):
		Log.error("mod %s in %s skipped: id already loaded from %s" % [manifest.id, manifest.folder, placed[manifest.id].folder])
		return false
	for dependency: String in manifest.dependency_ids:
		var loaded: ModManifest = placed[dependency]
		# replacer has own version numbers ∴ only real mod is version checked
		if loaded.id == dependency and not ModManifest.is_version_at_least(loaded.version, manifest.dependency_versions[dependency]):
			Log.error("mod %s skipped: needs %s >= %s, has %s" % [manifest.id, dependency, manifest.dependency_versions[dependency], loaded.version])
			return false
	return true


static func _drop_mods_missing_capabilities(ordered: Array[ModManifest]) -> Array[ModManifest]:
	var provided: Dictionary[String, bool] = {}
	for manifest: ModManifest in _mods.values() + ordered:
		for capability: String in manifest.provides:
			provided[capability] = true
	var kept: Array[ModManifest] = []
	for manifest: ModManifest in ordered:
		var missing: Array[String] = []
		missing.assign(manifest.requires.filter(func(capability: String) -> bool: return not provided.has(capability)))
		if missing.is_empty():
			kept.append(manifest)
		else:
			Log.error("mod %s skipped: ∅ loaded mod provides %s" % [manifest.id, missing])
	return kept


static func _register_mod(manifest: ModManifest) -> void:
	_mods[manifest.id] = manifest
	# data mod has ∅ content folders, only patches + assets
	if manifest.is_data:
		return
	if manifest.is_general:
		_register_mod_uids(manifest)
	for kind: StringName in CONTENT_FOLDERS:
		if not _content_paths.has(kind):
			_content_paths[kind] = {}
		var directory: String = manifest.folder + CONTENT_FOLDERS[kind] + "/"
		for file: String in _list_content_files(manifest, CONTENT_FOLDERS[kind]):
			if file.get_extension() not in ["tres", "tscn"]:
				continue
			var content_id: String = "%s:%s" % [manifest.id, file.get_basename()]
			_content_paths[kind][content_id] = directory + file
			_content_ids_by_path[directory + file] = content_id
			# replacer answers to ids of replaced mod w/ same file name: base:x > my_mod:x
			for replaced: String in manifest.replaces:
				var replaced_id: String = "%s:%s" % [replaced, file.get_basename()]
				if not _content_paths[kind].has(replaced_id):
					_content_paths[kind][replaced_id] = directory + file


# game uid cache only knows game files ∴ uid:// refs inside mod would fall back to path w/ warning.
# Uid comes from file itself (.tscn/.tres header, .import, .gd.uid)
static func _register_mod_uids(manifest: ModManifest) -> void:
	var paths: PackedStringArray = []
	if manifest.zip_files.is_empty():
		paths = GeneralMods.list_files(manifest.folder)
	else:
		for file: String in manifest.zip_files:
			paths.append(manifest.folder + file)
	for path: String in paths:
		path = path.trim_suffix(".remap").trim_suffix(".import")
		if path.get_extension() == "uid":
			continue
		var uid: int = ResourceLoader.get_resource_uid(path)
		if uid == ResourceUID.INVALID_ID:
			continue
		if not ResourceUID.has_id(uid):
			ResourceUID.add_id(uid, path)
		elif ResourceUID.get_id_path(uid) != path:
			Log.error("%s: %s has uid of %s, refs to it go there" % [manifest.id, path, ResourceUID.get_id_path(uid)])


# zip mod = its file list ∵ load_resource_pack docs: DirAccess does not see packs mounted at runtime.
# Godot export zip has x.tres.remap for converted x.tres, loading x.tres follows remap
static func _list_content_files(manifest: ModManifest, folder_name: String) -> PackedStringArray:
	var files: PackedStringArray = []
	if not manifest.zip_files.is_empty():
		for file: String in manifest.zip_files:
			if file.get_base_dir() == folder_name:
				files.append(file.get_file().trim_suffix(".remap"))
		return files
	var directory: String = manifest.folder + folder_name + "/"
	if DirAccess.dir_exists_absolute(directory):
		files = ResourceLoader.list_directory(directory)
	return files


# mod code is game code ∴ never runs in editor, would also leak patches into saved files there
static func _call_mod_script(manifest: ModManifest, phase: StringName) -> void:
	if Engine.is_editor_hint():
		return
	if manifest.entry != "":
		SandboxMods.call_phase(manifest, phase)
	if manifest.get_script_path() == "":
		return
	if not _mod_scripts.has(manifest.id):
		var mod_script: ModMain = (load(manifest.get_script_path()) as GDScript).new() as ModMain
		if not mod_script:
			Log.error("%s: %s must extend ModMain" % [manifest.id, manifest.get_script_path()])
			return
		_mod_scripts[manifest.id] = mod_script
	_mod_scripts[manifest.id].call(phase, ModApi.new(manifest.id))


# [new <kind> <name>]: data mods have ∅ .tres ∴ made from based_on parent script + own fields,
# rest inherited in _resolve_profiles. Lives only in cache at path in mods content folder ∴ load(path) + ids work like files
static func _add_new_content(manifest: ModManifest) -> void:
	if Engine.is_editor_hint():
		return
	for section: String in manifest.get_new_sections():
		var target: PackedStringArray = section.trim_prefix(ModManifest.NEW_SECTION_PREFIX).split(" ", false)
		if target.size() != 2 or StringName(target[0]) not in INHERITING_KINDS:
			Log.error("%s: [%s] must be [new <%s> <name>]" % [manifest.id, section, "|".join(PackedStringArray(INHERITING_KINDS))])
			continue
		var kind: StringName = StringName(target[0])
		var content_id: String = "%s:%s" % [manifest.id, target[1]]
		var parent_id: String = str(manifest.config.get_value(section, "based_on", ""))
		var parent_path: String = get_content_path(kind, parent_id) if parent_id != "" else ""
		if parent_path == "" or get_content_path(kind, content_id) != "":
			Log.error("%s: [%s] needs based_on = id of loaded %s + a name no other %s has" % [manifest.id, section, kind, kind])
			continue
		var content: Profile = (load(parent_path).get_script() as GDScript).new()
		content.based_on = get_full_content_id(parent_id)
		for property: String in manifest.config.get_section_keys(section):
			if property != "based_on":
				_patch_property(manifest.id, section, content, property, manifest.config.get_value(section, property))
		var path: String = "%s%s/%s.tres" % [manifest.folder, CONTENT_FOLDERS[kind], target[1]]
		content.take_over_path(path)
		_patched_resources.append(content)
		if not _content_paths.has(kind):
			_content_paths[kind] = {}
		_content_paths[kind][content_id] = path
		_content_ids_by_path[path] = content_id


# [spawn <level id> <node name>]: checked on throwaway instance now ∴ typo fails on load, not in level
static func _add_level_spawns(manifest: ModManifest) -> void:
	if Engine.is_editor_hint():
		return
	for section: String in manifest.get_spawn_sections():
		var target: PackedStringArray = section.trim_prefix(ModManifest.SPAWN_SECTION_PREFIX).split(" ", false)
		var scene_id: String = str(manifest.config.get_value(section, "scene", ""))
		if target.size() != 2 or get_content_path(LEVEL_KIND, target[0]) == "" or get_content_path(SCENE_KIND, scene_id) == "":
			Log.error("%s: [%s] must be [spawn <level id> <node name>] w/ scene = <entity id>, both loaded" % [manifest.id, section])
			continue
		var instance: Node = instantiate_scene(scene_id)
		var values: Dictionary = {}
		var is_valid: bool = true
		for property: String in manifest.config.get_section_keys(section):
			if property in ["scene", "parent"]:
				continue
			if _patch_property(manifest.id, section, instance, property, manifest.config.get_value(section, property)):
				values[property] = instance.get(property)
			else:
				is_valid = false
		instance.free()
		if not is_valid:
			continue
		var level_id: String = get_full_content_id(target[0])
		if not _level_spawns.has(level_id):
			_level_spawns[level_id] = []
		_level_spawns[level_id].append({
			"mod": manifest.id, "name": target[1], "scene": scene_id,
			"parent": NodePath(str(manifest.config.get_value(section, "parent", "."))), "values": values,
		})


# file name on object field (texture, sound, font) = file in mod ∵ mod.cfg + sandbox cant hold objects.
# ∅ loaded mod w/ id (user layer) = value as is
static func _read_mod_value(mod_id: String, target_object: Object, property: String, value: Variant) -> Variant:
	if not value is String or not _mods.has(mod_id):
		return value
	for info: Dictionary in target_object.get_property_list():
		if info["name"] == property and info["type"] == TYPE_OBJECT:
			return _build_asset(_mods[mod_id], value)
	return value


# patch = sets fields on shared cached resource ∴ everything using it sees it, timing ∅ matters
static func _apply_mod_patches(manifest: ModManifest) -> void:
	# editor saving patched .tres would write patch into base file
	if Engine.is_editor_hint():
		return
	for section: String in manifest.get_patch_sections():
		# "patch item base:bread"
		var target: PackedStringArray = section.trim_prefix(ModManifest.PATCH_SECTION_PREFIX).split(" ", false)
		if target.size() != 2:
			Log.error("%s: [%s] must be [patch <%s> <id>]" % [manifest.id, section, "|".join(PackedStringArray(CONTENT_FOLDERS.keys()))])
			continue
		var values: Dictionary = {}
		for property: String in manifest.config.get_section_keys(section):
			values[property] = manifest.config.get_value(section, property)
		patch_content(manifest.id, StringName(target[0]), target[1], values)


# swaps whole asset ∴ only before anything loaded it, else users keep old one. Project theme deps
# are loaded before ModBoot but theme gets refreshed, see _refresh_project_theme
static func _apply_mod_assets(manifest: ModManifest) -> void:
	if Engine.is_editor_hint():
		return
	for section: String in manifest.get_asset_sections():
		var target: String = section.trim_prefix(ModManifest.ASSET_SECTION_PREFIX).strip_edges()
		var file: String = manifest.config.get_value(section, "file", "")
		if not ResourceLoader.exists(target):
			Log.error("%s: [%s] swaps asset that does not exist" % [manifest.id, section])
			continue
		var is_theme_dependency: bool = _is_project_theme_dependency(target)
		if ResourceLoader.has_cached(target) and not is_theme_dependency:
			var message: String = "%s: asset %s already in use, swap skipped, patch fields instead" % [manifest.id, target]
			if manifest.is_general:
				Log.warn(message)
			else:
				Log.error(message)
			continue
		var resource: Resource = _build_asset(manifest, file)
		if resource:
			resource.take_over_path(target)
			_patched_resources.append(resource)
			_is_project_theme_swapped = _is_project_theme_swapped or is_theme_dependency


static func _is_project_theme_dependency(path: String) -> bool:
	var theme_path: String = ProjectSettings.get_setting(PROJECT_THEME_SETTING, "")
	if theme_path == "":
		return false
	# "uid::::path"/"path"
	for dependency: String in ResourceLoader.get_dependencies(theme_path):
		if (dependency.get_slice("::", 2) if "::" in dependency else dependency) == path:
			return true
	return false


# REPLACE refreshes cached theme ThemeDB holds in place, its deps come from cache = swapped ones
static func _refresh_project_theme() -> void:
	if not _is_project_theme_swapped:
		return
	_is_project_theme_swapped = false
	ResourceLoader.load(ProjectSettings.get_setting(PROJECT_THEME_SETTING), "", ResourceLoader.CACHE_MODE_REPLACE)


# raw file > resource w/o import ∵ data mods hold no imported files
static func _build_asset(manifest: ModManifest, file: String) -> Resource:
	# own folder only
	if file.is_absolute_path() or ".." in file.replace("\\", "/").split("/"):
		Log.error("%s: %s must be a path inside mod folder" % [manifest.id, file])
		return null
	var path: String = manifest.folder + file
	if not FileAccess.file_exists(path):
		Log.error("%s: no file %s" % [manifest.id, file])
		return null
	match file.get_extension():
		"png", "jpg", "jpeg", "webp", "svg":
			var image: Image = Image.load_from_file(path)
			return ImageTexture.create_from_image(image) if image and not image.is_empty() else null
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ttf", "otf":
			var font: FontFile = FontFile.new()
			return font if font.load_dynamic_font(path) == OK else null
	Log.error("%s: %s is no asset type it can swap" % [manifest.id, file])
	return null


# core mods are 1 game ∴ 2 of them clashing = bug. w/ mod of player = load order decides, last wins
static func _report_conflict(first_mod_id: String, second_mod_id: String, what: String) -> void:
	var message: String = "%s + %s both %s, %s wins" % [first_mod_id, second_mod_id, what, second_mod_id]
	if is_core_mod(first_mod_id) and is_core_mod(second_mod_id):
		Log.error(message)
	else:
		Log.warn(message)


# checked on 1 throwaway instance now ∴ typo fails on load, not when scene is placed
static func _store_scene_patch(mod_id: String, label: String, path: String, scene_id: String, node_path: String, values: Dictionary) -> bool:
	var instance: Node = (load(path) as PackedScene).instantiate()
	var node: Node = instance.get_node_or_null(node_path)
	if not node:
		Log.error("%s: %s has no node %s" % [mod_id, label, node_path])
		instance.free()
		return false
	if not _scene_patches.has(scene_id):
		_scene_patches[scene_id] = []
	var is_patched: bool = true
	for property: String in values:
		if _patch_property(mod_id, label, node, property, values[property]):
			_scene_patches[scene_id].append({ "node": node_path, "property": property, "value": node.get(property) })
		else:
			is_patched = false
	instance.free()
	return is_patched


# saved = what .tres/.tscn could set too ∴ ∅ script swap, ∅ internal state (rule 15), ∅ resource_path
# editor-only counts ∵ Node3D position/rotation/scale are stored through transform
static func _is_saved_field(target_object: Object, property: String) -> bool:
	if property in ["script", "resource_path"]:
		return false
	for info: Dictionary in target_object.get_property_list():
		if info["name"] == property:
			return info["usage"] & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_EDITOR) != 0
	return false


# returns false + error when value cant go on property
static func _patch_property(mod_id: String, label: String, target_object: Object, property: String, value: Variant) -> bool:
	# cfg reads 40 as int, float field wants 40.0
	if typeof(target_object.get(property)) == TYPE_FLOAT and typeof(value) == TYPE_INT:
		value = float(value)
	if not property in target_object:
		Log.error("%s: %s has no %s" % [mod_id, label, property])
		return false
	if not _is_saved_field(target_object, property):
		Log.error("%s: %s.%s is no saved field (export/node property), only those can be patched" % [mod_id, label, property])
		return false
	var file_value: Variant = _read_mod_value(mod_id, target_object, property, value)
	# null = file missing/outside mod, error already logged
	if value is String and file_value == null:
		return false
	value = file_value
	var current: Variant = target_object.get(property)
	if current != null and typeof(current) != typeof(value):
		Log.error("%s: %s.%s is %s, patch gives %s" % [mod_id, label, property, type_string(typeof(current)), type_string(typeof(value))])
		return false
	var key: String = "%s.%s" % [label, property]
	if _patched_by.has(key) and _patched_by[key] != mod_id and mod_id != USER_LAYER_ID:
		_report_conflict(_patched_by[key], mod_id, "patch " + key)
	_patched_by[key] = mod_id
	# own value now ∴ parent changes stop reaching it
	var profile: Profile = target_object as Profile
	if profile and _inherited_fields.has(profile):
		_inherited_fields[profile].erase(property)
	target_object.set(property, value)
	if target_object is Resource:
		(target_object as Resource).emit_changed()
	return true
