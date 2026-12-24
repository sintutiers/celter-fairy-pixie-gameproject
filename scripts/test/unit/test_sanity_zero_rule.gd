# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [SanityZeroRule] what each rule does + rule pick. ENDING loads credits scene ∴ not here.
extends GameIsolatedTest

const ITEM_ID: String = "bread"
const NEWEST_ITEM_ID: String = "water"
const QUEST_ITEM_ID: String = "iron_nail"
const LevelStub: Script = preload("res://scripts/test/fixtures/level_stub.gd")
const DIALOGUE: DialogueResource = preload("res://mods/core/base/dialogue/world.dialogue")

var _player: PlayerBody
var _level: Node3D
var _first_sanctuary: SanityArea
var _second_sanctuary: SanityArea


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_player = add_test_player()


# balloon of woke dialogue + black behind it
func after_each() -> void:
	# freed while label starts typing = engine error in next test
	await wait_process_frames(3)
	for balloon: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if balloon is DialogueBalloon or balloon.name == &"StageFade":
			balloon.free()
#endregion


#region Tests
func test_fail_forward_wakes_in_last_entered_sanctuary() -> void:
	var rule: SanityZeroRule = _add_rule(SanityZeroRule.FAIL_FORWARD)
	_second_sanctuary.body_entered.emit(_player)
	_player.api.sanity.value = 0.0
	assert_eq(_player.global_position, _second_sanctuary.global_position + Vector3.UP)
	assert_eq(_player.api.sanity.value, rule.wake_sanity)


func test_fail_forward_wakes_on_marker_of_sanctuary() -> void:
	_add_rule(SanityZeroRule.FAIL_FORWARD)
	var wake_spot: Marker3D = Marker3D.new()
	wake_spot.position = Vector3(0, 0, 2)
	_second_sanctuary.add_child(wake_spot)
	_second_sanctuary.body_entered.emit(_player)
	_player.api.sanity.value = 0.0
	assert_eq(_player.global_position, wake_spot.global_position + Vector3.UP)


func test_fail_forward_takes_only_newest_item() -> void:
	_player.api.add_item(ITEM_ID)
	_player.api.add_item(NEWEST_ITEM_ID)
	_player.api.add_item(QUEST_ITEM_ID)
	_add_rule(SanityZeroRule.FAIL_FORWARD)
	_player.api.sanity.value = 0.0
	assert_true(_player.api.has_item(ITEM_ID), "older one stays")
	assert_false(_player.api.has_item(NEWEST_ITEM_ID), "newest one gone")
	assert_true(_player.api.has_item(QUEST_ITEM_ID), "you cant go on w/o it")


func test_waits_for_open_dialogue() -> void:
	var rule: SanityZeroRule = _add_rule(SanityZeroRule.FAIL_FORWARD)
	DialogueManager.dialogue_started.emit(DIALOGUE)
	_player.api.sanity.value = 0.0
	assert_eq(_player.api.sanity.value, 0.0, "still talking")
	DialogueManager.dialogue_ended.emit(DIALOGUE)
	assert_eq(_player.api.sanity.value, rule.wake_sanity)


func test_nothing_happens_when_dialogue_gave_sanity_back() -> void:
	_add_rule(SanityZeroRule.FAIL_FORWARD)
	DialogueManager.dialogue_started.emit(DIALOGUE)
	_player.api.sanity.value = 0.0
	_player.api.sanity.value = 5.0
	DialogueManager.dialogue_ended.emit(DIALOGUE)
	assert_eq(_player.api.sanity.value, 5.0)
	assert_eq(GameState.get_fact(SaveKeys.SANITY_ZERO_TIMES_FACT, 0), 0)


func test_reload_restarts_level_with_some_sanity() -> void:
	var rule: SanityZeroRule = _add_rule(SanityZeroRule.RELOAD)
	_player.api.sanity.value = 0.0
	assert_eq(_level.get(&"changed_to_paths"), [_level.scene_file_path])
	assert_eq(_player.api.sanity.value, rule.reload_sanity)


func test_below_zero_changes_nothing() -> void:
	_add_rule(SanityZeroRule.BELOW_ZERO)
	_player.global_position = Vector3(1, 2, 3)
	_player.api.sanity.value = 0.0
	assert_eq(_player.global_position, Vector3(1, 2, 3))
	assert_eq(_player.api.sanity.value, 0.0)


func test_fact_picks_rule_and_wins_after_reload() -> void:
	var rule: SanityZeroRule = _add_rule(SanityZeroRule.ENDING)
	GameState.set_fact(SaveKeys.SANITY_ZERO_RULE_FACT, SanityZeroRule.BELOW_ZERO)
	assert_eq(rule.rule, SanityZeroRule.BELOW_ZERO, "picked")
	assert_eq(_add_rule(SanityZeroRule.ENDING).rule, SanityZeroRule.BELOW_ZERO, "saved pick wins")
#endregion


#region Helpers
func _add_rule(rule_name: String) -> SanityZeroRule:
	_level = LevelStub.new()
	_first_sanctuary = _make_sanctuary(Vector3(10, 0, 0))
	_second_sanctuary = _make_sanctuary(Vector3(20, 0, 0))
	var rule: SanityZeroRule = SanityZeroRule.new()
	rule.rule = rule_name
	rule.rule_label = Label3D.new()
	rule.dialogue = DIALOGUE
	rule.add_child(rule.rule_label)
	for node: Node in [_first_sanctuary, _second_sanctuary, rule]:
		_level.add_child(node)
		node.owner = _level
	add_child_autofree(_level)
	return rule


func _make_sanctuary(position: Vector3) -> SanityArea:
	var sanctuary: SanityArea = SanityArea.new()
	sanctuary.profile = SanityAreaProfile.new()
	sanctuary.collision_mask = PlayerZone.PLAYER_LAYER
	sanctuary.position = position
	sanctuary.add_child(CollisionShape3D.new())
	sanctuary.add_to_group(SanityZeroRule.WAKE_GROUP)
	return sanctuary
#endregion
