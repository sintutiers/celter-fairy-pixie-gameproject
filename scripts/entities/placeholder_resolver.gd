# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Swaps every Load As Placeholder instance under a node for its scene, before any _ready.
## Keeps stored root edits, groups, node references to it + signal connections of owner scene.
## Not InstancePlaceholder.create_instance: in _enter_tree parent is busy adding children +
## it drops connections + node references.
## ⚠ Connection FROM a placeholder prints engine error on load (placeholder has no signals),
## still works after resolve but wire those in entity scene/code instead.
## Unsupported (fails loudly): children under placeholder, edits that are node path arrays.
class_name PlaceholderResolver
extends RefCounted


## Call from _enter_tree of root. Returns placeholder > its new instance.
static func resolve_placeholders(root: Node) -> Dictionary:
	var instances: Dictionary = {}
	for placeholder: InstancePlaceholder in _find_placeholders(root):
		var instance: Node = _replace_placeholder(placeholder)
		if instance:
			instances[placeholder] = instance
	if instances.is_empty():
		return instances
	var owners: Dictionary = {}
	for placeholder: InstancePlaceholder in instances:
		_apply_stored_node_paths(placeholder, instances[placeholder])
		if instances[placeholder].owner:
			owners[instances[placeholder].owner] = true
	for scene_owner: Node in owners:
		_rewire_owner_scene(scene_owner, instances)
	for placeholder: InstancePlaceholder in instances:
		placeholder.free()
	return instances


static func _find_placeholders(node: Node) -> Array[InstancePlaceholder]:
	var placeholders: Array[InstancePlaceholder] = []
	for child: Node in node.get_children():
		if child is InstancePlaceholder:
			placeholders.append(child)
		else:
			placeholders.append_array(_find_placeholders(child))
	return placeholders


# node paths are set later ∵ they can point into other placeholders not swapped yet
static func _replace_placeholder(placeholder: InstancePlaceholder) -> Node:
	var path: String = placeholder.get_instance_path()
	if placeholder.get_child_count() > 0:
		Log.error("%s: children under placeholder not supported, put them in %s" % [placeholder.name, path])
		return null
	var scene: PackedScene = load(path) as PackedScene
	if not scene:
		Log.error("%s: placeholder scene %s does not load" % [placeholder.name, path])
		return null
	var instance: Node = scene.instantiate()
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


# scene state still has the real connections + node paths, the live ones point at placeholders
static func _rewire_owner_scene(scene_owner: Node, instances: Dictionary) -> void:
	var scene: PackedScene = load(scene_owner.scene_file_path) as PackedScene if scene_owner.scene_file_path else null
	if not scene:
		Log.error("%s: owner w/o scene file, connections + node references to placeholders not fixed" % scene_owner.name)
		return
	var state: SceneState = scene.get_state()
	for node_index: int in state.get_node_count():
		if state.is_node_instance_placeholder(node_index):
			continue
		var node: Node = scene_owner.get_node_or_null(state.get_node_path(node_index))
		if not node:
			continue
		for property_index: int in state.get_node_property_count(node_index):
			var property: StringName = state.get_node_property_name(node_index, property_index)
			var current: Variant = node.get(property)
			if current is Object and current in instances:
				node.set(property, instances[current])
			elif current is Array:
				var items: Array = current
				for item_index: int in items.size():
					if items[item_index] is Object and items[item_index] in instances:
						items[item_index] = instances[items[item_index]]
	var replaced: Array = instances.values()
	for connection_index: int in state.get_connection_count():
		var source: Node = scene_owner.get_node_or_null(state.get_connection_source(connection_index))
		var target: Node = scene_owner.get_node_or_null(state.get_connection_target(connection_index))
		if not source or not target or not (source in replaced or target in replaced):
			continue
		var callable: Callable = Callable(target, state.get_connection_method(connection_index))
		var binds: Array = state.get_connection_binds(connection_index)
		if not binds.is_empty():
			callable = callable.bindv(binds)
		var unbinds: int = state.get_connection_unbinds(connection_index)
		if unbinds > 0:
			callable = callable.unbind(unbinds)
		var signal_name: StringName = state.get_connection_signal(connection_index)
		if not source.is_connected(signal_name, callable):
			source.connect(signal_name, callable, state.get_connection_flags(connection_index) | CONNECT_PERSIST)
