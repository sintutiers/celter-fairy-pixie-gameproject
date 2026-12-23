# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [MirrorPage] hides parts that were traded away.
extends GameIsolatedTest

var _mirror: MirrorPage


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_mirror = autofree(MirrorPage.new())
#endregion


#region Tests
func test_nothing_lost_hides_nothing() -> void:
	assert_eq(_mirror.get_lost_colors().size(), 0)


func test_lost_part_hides_its_colors() -> void:
	GameState.set_fact(SaveKeys.LOST_FACT_PREFIX + "hand", true)
	assert_eq(_mirror.get_lost_colors(), _mirror.part_colors["hand"])


# lost_colors in mirror.gdshader has 8 slots
func test_all_parts_fit_in_shader() -> void:
	for part: String in _mirror.part_colors:
		GameState.set_fact(SaveKeys.LOST_FACT_PREFIX + part, true)
	assert_lt(_mirror.get_lost_colors().size(), 9)


func test_unknown_part_errors() -> void:
	GameState.set_fact(SaveKeys.LOST_FACT_PREFIX + "tail", true)
	assert_eq(_mirror.get_lost_colors().size(), 0)
	assert_push_error("tail")


func test_debts_to_everyone_add_up() -> void:
	assert_eq(_mirror.get_total_debt(), 0)
	GameState.set_fact(SaveKeys.DEBT_FACT_PREFIX + "hedge", 1)
	GameState.set_fact(SaveKeys.DEBT_FACT_PREFIX + "teto", 2)
	assert_eq(_mirror.get_total_debt(), 3)
#endregion
