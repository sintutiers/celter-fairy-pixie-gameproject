# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [PlaceholderResolver] swaps placeholder for its scene w/ level edits, groups + connections kept.
extends GutTest

const LEVEL: PackedScene = preload("res://scripts/test/fixtures/placeholder_level.tscn")

var _level: Node


func before_each() -> void:
	_level = autofree(LEVEL.instantiate())
	PlaceholderResolver.resolve_placeholders(_level)


func test_placeholder_becomes_scene_in_same_spot() -> void:
	var entity: Node = _level.get_node_or_null("Entity")
	assert_is(entity, Timer)
	assert_eq(entity.get_index(), 1)
	assert_eq(entity.owner, _level)


func test_level_edits_and_groups_are_kept() -> void:
	var entity: Timer = _level.get_node("Entity")
	assert_eq(entity.wait_time, 5.0)
	assert_true(entity.is_in_group("placeholder_test"))


func test_connection_to_placeholder_moves_to_instance() -> void:
	var clock: Timer = _level.get_node("Clock")
	var entity: Timer = _level.get_node("Entity")
	assert_true(clock.timeout.is_connected(entity.start))
