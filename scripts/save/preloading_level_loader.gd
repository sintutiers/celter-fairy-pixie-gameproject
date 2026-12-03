# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [LevelLoader] that also loads scenes of level placeholders on threads while loading screen
## is up ∴ [PlaceholderResolver] finds them cached instead of loading each on main thread.
## load_level is LevelLoader one + _load_placeholder_scenes ∵ it has ∅ hook between load + instance.
class_name PreloadingLevelLoader
extends LevelLoader

# held until next level ∵ cache drops scenes ∅ holds before resolver loads them
var _placeholder_scenes: Array[PackedScene] = []


func load_level(level_path: String) -> void:
	if not scene_loader_node:
		await super.load_level(level_path)
		return
	if is_loading:
		return
	if is_instance_valid(current_level):
		current_level.queue_free()
		await current_level.tree_exited
		current_level = null
	current_level_path = level_path
	is_loading = true
	scene_loader_node.load_scene(level_path, true)
	if level_loading_screen:
		level_loading_screen.reset()
	level_load_started.emit()
	await scene_loader_node.scene_loaded
	var level_scene: PackedScene = scene_loader_node.get_resource()
	await _load_placeholder_scenes(level_scene)
	is_loading = false
	current_level = _attach_level(level_scene)
	if level_loading_screen:
		level_loading_screen.close()
	level_loaded.emit()
	await current_level.ready
	level_ready.emit()


func _load_placeholder_scenes(level_scene: PackedScene) -> void:
	_placeholder_scenes.clear()
	var paths: PackedStringArray = PlaceholderResolver.get_placeholder_scene_paths(level_scene)
	for path: String in paths:
		ResourceLoader.load_threaded_request(path, "PackedScene", true)
	for path: String in paths:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		var scene: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene
		if scene:
			_placeholder_scenes.append(scene)
