# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Swaps every Load As Placeholder instance under a node for its scene, before any _ready.
## Keeps stored root edits + groups. Not InstancePlaceholder.create_instance: it needs placeholder
## inside tree (not yet in _enter_tree of root), drops groups + sets values before scripts are swapped.
## ⚠ Nothing in level may point at a placeholder (connection, node export): it gets the placeholder,
## not the thing. Things talk to level through facts + groups instead.
## Scene that is mod content ([ModLoader] scene kind) spawns as scene mods replaced it w/
## ([method ModLoader.get_active_scene_id]) + gets its mod scene patches after level edits ∴ mod wins over placement value.
## Unsupported (fails loudly): children under placeholder, edits that are node path arrays.
class_name PlaceholderResolver
extends RefCounted


## Call from _enter_tree of root. Returns placeholder > its new instance.
static func resolve_placeholders(root: Node) -> Dictionary:
	var instances: Dictionary = {}
	# owned off ∴ spawner + test zoos w/o level owner are found too
	for placeholder: InstancePlaceholder in root.find_children("*", "InstancePlaceholder", true, false):
		var instance: Node = _replace_placeholder(placeholder)
		if instance:
			instances[placeholder] = instance
	if instances.is_empty():
		return instances
	for placeholder: InstancePlaceholder in instances:
		_apply_stored_node_paths(placeholder, instances[placeholder])
	for placeholder: InstancePlaceholder in instances:
		placeholder.free()
	return instances


## Scene paths placeholders of scene (+ scenes it instances) spawn, after mod swaps. Loader
## loads them on threads before instancing level ∴ resolving finds them cached.
static func get_placeholder_scene_paths(scene: PackedScene) -> PackedStringArray:
	var paths: PackedStringArray = []
	var state: SceneState = scene.get_state()
	for index: int in state.get_node_count():
		var found: PackedStringArray = []
		if state.is_node_instance_placeholder(index):
			found.append(_get_spawned_path(state.get_node_instance_placeholder(index)))
		elif state.get_node_instance(index):
			found = get_placeholder_scene_paths(state.get_node_instance(index))
		for path: String in found:
			if path != "" and path not in paths:
				paths.append(path)
	return paths


# "" for scene outside mods (player) = path itself, else lookup goes through registry ∴ mods can swap it.
# "" when its mod is off/replaced by one w/o this scene
static func _get_spawned_path(path: String) -> String:
	var scene_id: String = ModLoader.get_content_id(path)
	if scene_id == "":
		return path
	return ModLoader.get_content_path(ModLoader.SCENE_KIND, ModLoader.get_active_scene_id(scene_id))


# node paths are set later ∵ they can point into other placeholders not swapped yet
static func _replace_placeholder(placeholder: InstancePlaceholder) -> Node:
	var path: String = placeholder.get_instance_path()
	if placeholder.get_child_count() > 0:
		Log.error("%s: children under placeholder not supported, put them in %s" % [placeholder.name, path])
		return null
	var scene_id: String = ModLoader.get_content_id(path)
	if scene_id != "":
		scene_id = ModLoader.get_active_scene_id(scene_id)
	path = _get_spawned_path(path)
	# its mod is off/replaced by one w/o this scene ∴ thing is gone from level, not broken
	if path == "":
		Log.info("%s: scene %s not loaded by any mod, not spawned" % [placeholder.name, scene_id])
		return null
	var scene: PackedScene = load(path) as PackedScene
	if not scene:
		Log.error("%s: placeholder scene %s does not load" % [placeholder.name, path])
		return null
	var instance: Node = scene.instantiate()
	# before level edits ∵ swapping script resets fields
	if scene_id != "":
		ModLoader.apply_scene_scripts(scene_id, instance)
	instance.name = placeholder.name
	var values: Dictionary = placeholder.get_stored_values()
	for property: StringName in values:
		var value: Variant = values[property]
		if value is NodePath:
			continue
		if not property in instance:
			Log.error("%s: %s has no property %s, level edit skipped" % [placeholder.name, path, property])
		elif value is Array and (value as Array).any(func(item: Variant) -> bool: return item is NodePath):
			Log.error("%s: %s is node array, set it in %s instead" % [placeholder.name, property, path])
		else:
			instance.set(property, value)
	if scene_id != "":
		ModLoader.apply_scene_patches(scene_id, instance)
	for group: StringName in placeholder.get_groups():
		instance.add_to_group(group, true)
	var parent: Node = placeholder.get_parent()
	var index: int = placeholder.get_index()
	var scene_owner: Node = placeholder.owner
	parent.remove_child(placeholder)
	parent.add_child(instance)
	parent.move_child(instance, index)
	instance.owner = scene_owner
	return instance


# instance sits where placeholder was ∴ same relative paths
static func _apply_stored_node_paths(placeholder: InstancePlaceholder, instance: Node) -> void:
	var values: Dictionary = placeholder.get_stored_values()
	for property: StringName in values:
		var value: Variant = values[property]
		if not value is NodePath or not property in instance:
			continue
		if instance.get(property) is NodePath:
			instance.set(property, value)
			continue
		var target: Node = instance.get_node_or_null(value)
		if not target:
			Log.error("%s: %s points at missing node %s" % [instance.name, property, value])
		instance.set(property, target)
