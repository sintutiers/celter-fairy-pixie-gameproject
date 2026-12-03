# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ShrinkingSanctuary] size from tree quest stage ∴ watered roots stay watered after reload,
## regrow wins room back but last root still kills it. Quest + regrow are facts ∴ [GameIsolatedTest].
extends GameIsolatedTest

const QUEST_ID: String = "feed_tree"
const START_RADIUS: float = 6.0
const TASKS: int = 3
# quest stage while 0 tasks are done
const FIRST_STAGE: int = 1


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
#endregion


#region Tests
func test_radius_comes_from_quest_stage_on_load() -> void:
	GameState.set_fact(QuestData.get_stage_fact_key(QUEST_ID), FIRST_STAGE + 1)
	var sanctuary: ShrinkingSanctuary = _add_sanctuary()
	assert_almost_eq(sanctuary.disc.radius, START_RADIUS * (1.0 - 1.0 / TASKS), 0.001, "1 task done")
	assert_true(sanctuary.disc.visible)


func test_dead_on_load_when_all_roots_done() -> void:
	GameState.set_fact(QuestData.get_stage_fact_key(QUEST_ID), FIRST_STAGE + TASKS)
	var sanctuary: ShrinkingSanctuary = _add_sanctuary()
	assert_false(sanctuary.disc.visible)


func test_regrow_is_saved_but_last_root_still_kills() -> void:
	GameState.set_fact(QuestData.get_stage_fact_key(QUEST_ID), FIRST_STAGE + TASKS - 1)
	var sanctuary: ShrinkingSanctuary = _add_sanctuary()
	sanctuary.regrow()
	assert_eq(GameState.get_fact(sanctuary.get_regrown_fact_key(), 0), 1)
	watch_signals(sanctuary)
	sanctuary.shrink_profile.shrink_time = 0.01
	sanctuary.complete_task()
	await wait_for_signal(sanctuary.died, 1.0)
	assert_signal_emitted(sanctuary, "died")


func test_task_wo_setup_errors_instead_of_crash() -> void:
	var sanctuary: ShrinkingSanctuary = _add_sanctuary(false)
	assert_push_error("needs CollisionShape3D w/ CylinderShape3D + disc")
	sanctuary.complete_task()
	assert_push_error("complete_task() ignored")
	sanctuary.regrow()
	assert_push_error("regrow() ignored")
#endregion


#region Helpers
# has_disc false = broken setup
func _add_sanctuary(has_disc: bool = true) -> ShrinkingSanctuary:
	var sanctuary: ShrinkingSanctuary = ShrinkingSanctuary.new()
	sanctuary.collision_mask = PlayerZone.PLAYER_LAYER
	sanctuary.task_quest_id = QUEST_ID
	# own profile ∵ base:shrinking_sanctuary is shared w/ every other test
	sanctuary.shrink_profile = ShrinkingSanctuaryProfile.new()
	sanctuary.shrink_profile.tasks = TASKS
	sanctuary.task_quest_first_stage = FIRST_STAGE
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = START_RADIUS
	collision.shape = shape
	sanctuary.add_child(collision)
	var disc: CSGCylinder3D = CSGCylinder3D.new()
	disc.radius = START_RADIUS
	sanctuary.add_child(disc)
	if has_disc:
		sanctuary.disc = disc
	add_child_autofree(sanctuary)
	return sanctuary
#endregion
