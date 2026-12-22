# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
@icon("res://scripts/components/teto_kidnapp_miku.png")
## Base class for everything that lives on character as component.
## Dependencies are plain typed fields, not [code]@export[/code]: body ([PlayerBody]) sets them in its _enter_tree
## ∴ before both hooks. Check them in _on_setup.
## ⚠ Subclass of other component (e.g. [Movement3DComponent]) must call [code]super()[/code] in hooks.
class_name Component
extends Node


## Null when ∅ is found, warns too when warn is true. Several = error + first one.
static func find_descendant_of_type(root: Node, type: Variant, warn: bool = false) -> Node:
	return find_node_of_type(root.find_children("*", "", true, false), type, root, warn)


## For callers looking up many types ∴ tree is walked once. nodes = descendants of root.
static func find_node_of_type(nodes: Array[Node], type: Variant, root: Node, warn: bool = false) -> Node:
	var found: Node = null
	for node: Node in nodes:
		if not is_instance_of(node, type):
			continue
		if found:
			Log.error("%s: more than one %s, using %s and not %s" % [root.name, type, found.name, node.name])
			break
		found = node
	if not found and warn:
		Log.warn("%s: no %s found" % [root.name, type])
	return found


## Null when ∅ player/∅ such component. For HUD + world things, components get theirs from body.
static func find_local_player_component(tree: SceneTree, type: Variant) -> Node:
	var api: PlayerApi = PlayerApi.find_local_player_api(tree)
	return find_descendant_of_type(api.body, type) if api and api.body else null


func _ready() -> void:
	_on_ready()
	_on_setup.call_deferred()


## Dependencies are set, siblings may not be ready yet.
func _on_ready() -> void:
	pass


## Deferred ∴ every sibling is ready.
func _on_setup() -> void:
	pass


## Pushes one error naming every null value ([code]{ "label": value }[/code]), true when all are set.
func _require_dependencies(dependencies: Dictionary) -> bool:
	var missing: PackedStringArray = PackedStringArray()
	for dependency_name: String in dependencies:
		if not dependencies[dependency_name]:
			missing.append(dependency_name)
	if not missing.is_empty():
		Log.error("%s: missing required dependencies: %s" % [name, ", ".join(missing)])
	return missing.is_empty()
