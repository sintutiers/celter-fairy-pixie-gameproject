# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ExplanationZone] tells panel when player enters/leaves, loads its text
## + marks it read in journal, [method Journal.find_journal_entries] reads it back.
## Uses real showcase entry FACT_KEY ∵ text lives in journal/ of base mod.
## Player is driven through body_entered + body_exited ∴ no physics overlap needed.
## Entry is saved ∴ [GameIsolatedTest].
extends GameIsolatedTest

const FACT_KEY: String = "journal.base:movement.showcase_wall_jump"

var _body: PlayerBody


#region Setup/Teardown
# body not in tree ∴ it wires ∅, only carries api zone looks for
func before_each() -> void:
	super()
	_body = autofree(PlayerBody.new())
	_body.api = PlayerApi.new(null, null)
#endregion


#region Tests
func test_player_entering_and_leaving_is_signalled() -> void:
	var zone: ExplanationZone = _add_zone()
	watch_signals(zone)
	zone.body_entered.emit(_body)
	zone.body_exited.emit(_body)
	assert_signal_emitted_with_parameters(zone, "player_entered", [zone])
	assert_signal_emitted_with_parameters(zone, "player_exited", [zone])


func test_body_without_api_is_ignored() -> void:
	var zone: ExplanationZone = _add_zone()
	watch_signals(zone)
	zone.body_entered.emit(autofree(Node3D.new()))
	assert_signal_not_emitted(zone, "player_entered")


func test_zone_loads_text_from_journal_file() -> void:
	var zone: ExplanationZone = _add_zone()
	assert_eq(zone.text, FileAccess.get_file_as_string(Journal.get_journal_file_path(FACT_KEY)))
	assert_string_starts_with(zone.text, "# ")


func test_entering_marks_journal_entry_read() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone()
	zone.body_entered.emit(_body)
	var entries: Dictionary[String, String] = Journal.find_journal_entries(GameState.get_all_facts())
	assert_eq(entries.size(), 1)
	assert_eq(entries.get(FACT_KEY), zone.text)
	assert_eq(ExplanationZone.last_entered_fact_key, FACT_KEY)


func test_journal_written_only_on_first_read() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone()
	watch_signals(GameState.events)
	zone.body_entered.emit(_body)
	zone.body_entered.emit(_body)
	assert_signal_emit_count(GameState.events, "fact_changed", 1)


func test_auto_open_count_is_saved() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone()
	zone.add_auto_open_count()
	zone.add_auto_open_count()
	var reloaded: ExplanationZone = _add_zone()
	assert_eq(reloaded.get_auto_open_count(), 2)


func test_only_first_walk_ins_open_popup_and_first_pauses() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone()
	zone.auto_open_limit = 2
	assert_eq(zone.register_walk_in(true), ExplanationZone.WalkInOpen.PAUSING)
	assert_eq(zone.register_walk_in(true), ExplanationZone.WalkInOpen.OPEN)
	assert_eq(zone.register_walk_in(true), ExplanationZone.WalkInOpen.NONE)


func test_walk_in_w_option_off_opens_nothing_and_counts_nothing() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone()
	assert_eq(zone.register_walk_in(false), ExplanationZone.WalkInOpen.NONE)
	assert_eq(zone.get_auto_open_count(), 0)
#endregion


#region Helpers
# shape + player layer ∴ zone passes its own load check, id + group = FACT_KEY
func _add_zone() -> ExplanationZone:
	var zone: ExplanationZone = ExplanationZone.new()
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.persistent_id = "showcase_wall_jump"
	zone.group = "movement"
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	return zone
#endregion
