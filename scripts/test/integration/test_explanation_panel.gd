# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ExplanationPanel] in explanation zoo, keys sent as real input through [GutInputSender].
## Walk in = zone signal ∴ no player or physics needed. Input is flushed at once ∴ works while
## tree is paused, GUT waits stop there. Zoo shows real journal entry basics/showcase_start.
## Auto open count is saved ∴ [GameIsolatedTest].
extends GameIsolatedTest

const ZOO_SCENE: PackedScene = preload("res://scripts/test/zoos/explanation_zoo.tscn")

var _zone: ExplanationZone
var _panel: ExplanationPanel
var _box: Control
var _sender: GutInputSender


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_set_auto_explanations(true)
	var zoo: Node = ZOO_SCENE.instantiate()
	add_child_autofree(zoo)
	_zone = zoo.get_node(^"ExplanationZone") as ExplanationZone
	_panel = zoo.get_node(^"ExplanationPanel") as ExplanationPanel
	_box = _panel.get_node(^"%Box") as Control
	_sender = GutInputSender.new(Input)
	_sender.set_auto_flush_input(true)


func after_each() -> void:
	_sender.release_all()
	# open popup would keep tree paused for next test
	get_tree().paused = false
	_set_auto_explanations(false)
#endregion


#region Tests
func test_first_walk_in_pauses_until_closed() -> void:
	_zone.player_entered.emit(_zone)
	assert_true(_box.visible, "opens by itself")
	assert_true(get_tree().paused, "first open pauses")
	_sender.action_down(&"ui_cancel")
	assert_false(_box.visible)
	assert_false(get_tree().paused)


func test_later_walk_in_opens_without_pause() -> void:
	_zone.auto_open_limit = 2
	_walk_in_and_close()
	_zone.player_exited.emit(_zone)
	_zone.player_entered.emit(_zone)
	assert_true(_box.visible)
	assert_false(get_tree().paused)


func test_walk_in_past_limit_stays_closed() -> void:
	_walk_in_and_close()
	_zone.player_exited.emit(_zone)
	_zone.player_entered.emit(_zone)
	assert_false(_box.visible)


func test_toggle_key_reopens_inside_zone_without_pause() -> void:
	_walk_in_and_close()
	_sender.action_down(ExplanationPanel.TOGGLE_ACTION)
	assert_true(_box.visible)
	assert_false(get_tree().paused)


func test_option_off_keeps_popup_closed() -> void:
	_set_auto_explanations(false)
	_zone.player_entered.emit(_zone)
	assert_false(_box.visible)
	assert_false(get_tree().paused)
#endregion


#region Helpers
func _walk_in_and_close() -> void:
	_zone.player_entered.emit(_zone)
	_sender.action_down(&"ui_cancel").action_up(&"ui_cancel")


# in-memory config from pre_run_hook.gd, set_config would write player options to disk
func _set_auto_explanations(is_on: bool) -> void:
	PlayerConfig.config_file.set_value(AppSettings.GAME_SECTION, GameSettings.AUTO_EXPLANATIONS_KEY, is_on)
#endregion
