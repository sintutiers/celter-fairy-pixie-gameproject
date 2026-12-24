# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [MirrorPage] adds up open debts.
extends GameIsolatedTest

var _mirror: MirrorPage


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_mirror = autofree(MirrorPage.new())
#endregion


#region Tests
func test_debts_to_everyone_add_up() -> void:
	assert_eq(_mirror.get_total_debt(), 0)
	GameState.set_fact(SaveKeys.DEBT_FACT_PREFIX + "hedge", 1)
	GameState.set_fact(SaveKeys.DEBT_FACT_PREFIX + "teto", 2)
	assert_eq(_mirror.get_total_debt(), 3)
#endregion
