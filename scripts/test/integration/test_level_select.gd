# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Dev level select of main menu. Test stands in for SceneLoader ∵ real scene change would remove GUT.
extends GameIsolatedTest

const MAIN_MENU_SCENE: PackedScene = preload("res://scenes/menus/main_menu/main_menu.tscn")
const MAX_WAIT_SECONDS: float = 2.0

var _menu: MainMenu
var _window: PopupWindowSceneContainer
var _loaded_scene_path: String
var _is_window_settled_at_load: bool


#region Setup/Teardown
func before_each() -> void:
	super()
	_loaded_scene_path = ""
	_is_window_settled_at_load = false
	_menu = MAIN_MENU_SCENE.instantiate()
	# music controller would keep it playing after test
	_menu.get_node(^"BackgroundMusicPlayer").free()
	add_child_autofree(_menu)
	_menu.scene_loader_node = self
#endregion


#region Tests
# scene change while popup is still entering tree crashes engine
func test_picked_level_loads_after_popup_settled() -> void:
	(_menu.get_node(^"%LevelSelectButton") as Button).pressed.emit()
	_window = _menu.sub_menu as PopupWindowSceneContainer
	assert_true(await wait_until(_is_window_moved_out_of_menu, MAX_WAIT_SECONDS), "popup opened")

	var level_buttons: Array[Node] = _window.instance.get_node(^"%LevelButtonsContainer").get_children()
	assert_gt(level_buttons.size(), 0, "lists levels")
	(level_buttons[0] as Button).pressed.emit()
	assert_true(await wait_until(_is_scene_loaded, MAX_WAIT_SECONDS), "game scene requested")

	assert_eq(_loaded_scene_path, _menu.get_game_scene_path())
	assert_true(_is_window_settled_at_load, "popup done moving before scene change")
	assert_ne(GameState.get_checkpoint_level_path(), "", "picked level is saved")
#endregion


#region Helpers
## Called by [MainMenu] instead of SceneLoader.
func load_scene(scene_path: String) -> void:
	_loaded_scene_path = scene_path
	# children enter tree after tree_entered of window ∴ outside = still in middle of move
	_is_window_settled_at_load = not is_instance_valid(_window) or _window.content_container.is_inside_tree()


func _is_window_moved_out_of_menu() -> bool:
	return _window.get_parent() != _menu


func _is_scene_loaded() -> bool:
	return _loaded_scene_path != ""
#endregion
