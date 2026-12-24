# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [DebtCollector] comes only when owed, at low sanity, never over [SanityZeroRule].
extends GameIsolatedTest

const CREDITOR: String = "hedge"

var _player: PlayerBody
var _thing: InteractableThing


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_player = PlayerBody.new()
	var sanity: SanityComponent = SanityComponent.new()
	sanity.value = sanity.max_sanity
	for component: Node in [sanity, InputComponent.new(), InteractionComponent.new()]:
		_player.add_child(component)
	add_child_autofree(_player)
	_thing = InteractableThing.new()
	var collector: DebtCollector = DebtCollector.new()
	collector.creditor = CREDITOR
	_thing.add_child(collector)
	add_child_autofree(_thing)
	watch_signals(_thing)
#endregion


#region Tests
func test_comes_at_low_sanity_when_owed() -> void:
	_player.api.add_debt_to(CREDITOR, 1)
	_player.api.sanity.value = 1.0
	assert_signal_emit_count(_thing, "started", 1)


func test_stays_away_when_nothing_is_owed() -> void:
	_player.api.sanity.value = 1.0
	assert_signal_not_emitted(_thing, "started")


func test_leaves_sanity_zero_to_its_rule() -> void:
	_player.api.add_debt_to(CREDITOR, 1)
	_player.api.sanity.value = 0.0
	assert_signal_not_emitted(_thing, "started")
#endregion
