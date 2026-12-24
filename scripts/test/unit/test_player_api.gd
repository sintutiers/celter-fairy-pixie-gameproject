# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [PlayerApi] contract .dialogue files rely on.
extends GameIsolatedTest

# any quest works, stage count is read from it
const QUEST_ID: String = "feed_tree"
const ITEM_ID: String = "bread"

var _api: PlayerApi


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	var inventory: InventoryComponent = autofree(InventoryComponent.new())
	var sanity: SanityComponent = autofree(SanityComponent.new())
	_api = PlayerApi.new(inventory, sanity)
#endregion


#region Items
func test_given_item_is_carried() -> void:
	assert_true(_api.add_item(ITEM_ID, 2))
	assert_true(_api.has_item(ITEM_ID, 2))
	assert_false(_api.has_item(ITEM_ID, 3))


func test_given_item_is_saved_by_id() -> void:
	_api.add_item(ITEM_ID, 2)
	# save holds full id
	assert_eq(GameState.get_or_create_state().inventory.get(ModLoader.get_full_content_id(ITEM_ID)), 2)


func test_removing_more_than_carried_removes_nothing() -> void:
	_api.add_item(ITEM_ID)
	assert_false(_api.remove_item(ITEM_ID, 2))
	assert_true(_api.has_item(ITEM_ID))
#endregion


#region Mirror
func test_look_in_mirror_asks_menu_for_it() -> void:
	watch_signals(GameState.events)
	_api.look_in_mirror()
	assert_signal_emitted(GameState.events, "mirror_requested")
#endregion


#region Quests
func test_quest_goes_from_not_started_through_stages_to_done() -> void:
	assert_eq(_api.get_quest_stage(QUEST_ID), -1, "not started")
	assert_false(_api.is_quest_started(QUEST_ID))
	var stage_count: int = QuestData.load_quest_by_id(QUEST_ID).stages.size()
	for stage: int in stage_count:
		_api.advance_quest(QUEST_ID)
		assert_eq(_api.get_quest_stage(QUEST_ID), stage)
		assert_true(_api.is_quest_started(QUEST_ID))
		assert_false(_api.is_quest_done(QUEST_ID))
	_api.advance_quest(QUEST_ID)
	assert_true(_api.is_quest_done(QUEST_ID))


func test_advancing_quest_tells_fact_listeners() -> void:
	watch_signals(GameState.events)
	_api.advance_quest(QUEST_ID)
	assert_signal_emitted_with_parameters(GameState.events, "fact_changed", [QuestData.get_stage_fact_key(QUEST_ID), 0])


func test_advancing_done_quest_errors() -> void:
	var stage_count: int = QuestData.load_quest_by_id(QUEST_ID).stages.size()
	for _advance: int in stage_count + 1:
		_api.advance_quest(QUEST_ID)
	_api.advance_quest(QUEST_ID)
	assert_push_error("already done")
	assert_eq(_api.get_quest_stage(QUEST_ID), stage_count, "stays done")
#endregion


#region Sanity
# FDD stage 0 = full
func test_sanity_stage_counts_like_fdd() -> void:
	_api.sanity.profile.max_sanity = 100.0
	_api.sanity.profile.thresholds = PackedFloat32Array([0.25, 0.5, 0.75])
	_api.sanity.value = 80.0
	assert_eq(_api.get_sanity_stage(), 0)
	_api.sanity.value = 30.0
	assert_eq(_api.get_sanity_stage(), 2)
	_api.sanity.value = 10.0
	assert_eq(_api.get_sanity_stage(), 3)


# dialogue only calls add_sanity ∴ its losses must be felt too
func test_negative_sanity_plays_hit_effects() -> void:
	_api.sanity.value = 80.0
	watch_signals(_api.sanity)
	_api.add_sanity(-20.0)
	assert_eq(_api.sanity.value, 60.0)
	assert_signal_emitted_with_parameters(_api.sanity, "damaged", [20.0])
#endregion


#region Facts
func test_opinion_adds_up_and_may_go_below_zero() -> void:
	_api.add_opinion("teto", 2)
	_api.add_opinion("teto", -3)
	assert_eq(_api.get_opinion("teto"), -1)


func test_favor_cannot_be_spent_below_zero() -> void:
	assert_true(_api.add_favor_from("fairy", 2))
	assert_false(_api.add_favor_from("fairy", -3))
	assert_push_error("cannot add -3")
	assert_eq(_api.get_favor_from("fairy"), 2)


func test_debt_cannot_be_paid_below_zero() -> void:
	assert_true(_api.add_debt_to("fairy", 1))
	assert_false(_api.add_debt_to("fairy", -2))
	assert_push_error("cannot add -2")
	assert_eq(_api.get_debt_to("fairy"), 1)


func test_favor_and_debt_are_separate() -> void:
	_api.add_favor_from("fairy", 2)
	_api.add_debt_to("fairy", 1)
	assert_eq(_api.get_favor_from("fairy"), 2)
	assert_eq(_api.get_debt_to("fairy"), 1)


func test_ledger_text_lists_open_favors_and_debts() -> void:
	assert_eq(_api.get_ledger_text(), "")
	_api.add_favor_from("fairy", 1)
	_api.add_debt_to("fairy", 2)
	_api.add_debt_to("hedge", 1)
	_api.add_favor_from("cassie", 1)
	_api.add_favor_from("cassie", -1)
	assert_eq(_api.get_ledger_text(), "Fairy: owes you 1, you owe 2.\nHedge: you owe 1.", "paid off cassie is left out")


# real entry ∵ file must exist
func test_journal_entry_is_written_once() -> void:
	watch_signals(GameState.events)
	_api.add_journal_entry("showcase_jump")
	_api.add_journal_entry("showcase_jump")
	assert_true(_api.get_fact("journal.base:showcase_jump"))
	assert_signal_emit_count(GameState.events, "fact_changed", 1)


func test_trades_stop_at_npc_limit() -> void:
	for trade: int in PlayerApi.TRADE_LIMITS["teto"]:
		assert_true(_api.can_trade_with("teto"))
		_api.add_trade_with("teto")
	assert_false(_api.can_trade_with("teto"))
	assert_true(_api.can_trade_with("fairy"))


func test_trade_with_npc_without_limit_errors() -> void:
	assert_false(_api.can_trade_with("nobody"))
	assert_push_error("no trade limit")


func test_totals_count_everyone() -> void:
	assert_eq(_api.get_total_favors(), 0)
	assert_false(_api.spend_any_favor(), "nobody owes")
	_api.add_favor_from("cassie", 1)
	_api.add_debt_to("hedge", 1)
	_api.add_debt_to("teto", 2)
	assert_eq(_api.get_total_favors(), 1)
	assert_eq(_api.get_total_debt(), 3)
	assert_true(_api.spend_any_favor())
	assert_eq(_api.get_favor_from("cassie"), 0)


func test_use_stops_at_limit() -> void:
	assert_true(_api.try_use("teto.said_name", 2))
	assert_true(_api.can_use("teto.said_name", 2), "checking does not count")
	assert_true(_api.try_use("teto.said_name", 2))
	assert_false(_api.try_use("teto.said_name", 2))
	assert_true(_api.can_use("world.well_clean"), "keys count apart")


func test_level_flag_belongs_to_current_level() -> void:
	GameState.set_current_level_path("uid://test_level_a")
	_api.set_level_flag("test.door_open")
	assert_true(_api.get_level_flag("test.door_open"))
	GameState.set_current_level_path("uid://test_level_b")
	assert_false(_api.get_level_flag("test.door_open"))
#endregion


#region Missing components
func test_item_call_without_inventory_errors() -> void:
	var api: PlayerApi = PlayerApi.new(null, null)
	assert_false(api.add_item(ITEM_ID))
	assert_push_error("no InventoryComponent")


func test_add_sanity_without_sanity_errors() -> void:
	var api: PlayerApi = PlayerApi.new(null, null)
	api.add_sanity(10.0)
	assert_push_error("no SanityComponent")
#endregion
