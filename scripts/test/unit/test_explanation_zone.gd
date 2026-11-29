# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ExplanationZone] tells panel when player enters/leaves, splits text in title + pages
## + writes it into journal, [method ExplanationZone.find_journal_entries] reads it back.
## Player is driven through body_entered + body_exited ∴ no physics overlap needed.
## Entry is saved ∴ [SaveIsolatedTest].
extends SaveIsolatedTest

const TEXT: String = "WALL JUMP:\nHold into wall to slide."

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
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	watch_signals(zone)
	zone.body_entered.emit(_body)
	zone.body_exited.emit(_body)
	assert_signal_emitted_with_parameters(zone, "player_entered", [zone])
	assert_signal_emitted_with_parameters(zone, "player_exited", [zone])


func test_body_without_api_is_ignored() -> void:
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	watch_signals(zone)
	zone.body_entered.emit(autofree(Node3D.new()))
	assert_signal_not_emitted(zone, "player_entered")


func test_entering_writes_journal_entry() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	zone.body_entered.emit(_body)
	var entries: Dictionary[String, String] = ExplanationZone.find_journal_entries(GameState.get_all_facts())
	assert_eq(entries.size(), 1)
	assert_eq(entries.get("journal.movement.test_wall_jump"), TEXT)
	assert_eq(ExplanationZone.last_entered_fact_key, "journal.movement.test_wall_jump")


func test_journal_written_only_when_text_is_new() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	watch_signals(zone)
	zone.body_entered.emit(_body)
	zone.body_entered.emit(_body)
	assert_signal_emit_count(zone, "journal_written", 1)


func test_auto_open_count_is_saved() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	zone.add_auto_open_count()
	zone.add_auto_open_count()
	var reloaded: ExplanationZone = _add_zone("test_wall_jump")
	assert_eq(reloaded.get_auto_open_count(), 2)


func test_only_first_walk_ins_open_popup_and_first_pauses() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	zone.auto_open_limit = 2
	assert_eq(zone.register_walk_in(true), ExplanationZone.WalkInOpen.PAUSING)
	assert_eq(zone.register_walk_in(true), ExplanationZone.WalkInOpen.OPEN)
	assert_eq(zone.register_walk_in(true), ExplanationZone.WalkInOpen.NONE)


func test_walk_in_w_option_off_opens_nothing_and_counts_nothing() -> void:
	GameState.start_game()
	var zone: ExplanationZone = _add_zone("test_wall_jump")
	assert_eq(zone.register_walk_in(false), ExplanationZone.WalkInOpen.NONE)
	assert_eq(zone.get_auto_open_count(), 0)


func test_group_comes_from_fact_key() -> void:
	assert_eq(ExplanationZone.get_group_from_fact_key("journal.movement.test_a"), "movement")
	assert_eq(ExplanationZone.get_group_from_fact_key("journal.test_a"), ExplanationZone.UNGROUPED, "saves from before groups")


func test_index_links_every_entry_under_its_group() -> void:
	var entries: Dictionary[String, String] = {"journal.movement.a": "JUMP:\nhop", "journal.sanity.b": "DRAIN\nslow"}
	var index: String = JournalBook.build_index_bbcode(entries)
	assert_string_contains(index, "[b]Movement[/b]")
	assert_string_contains(index, "[url=journal.movement.a]JUMP[/url]")
	assert_string_contains(index, "[url=journal.sanity.b]DRAIN[/url]")


func test_empty_index_says_end_of_journal() -> void:
	var no_entries: Dictionary[String, String] = {}
	assert_string_contains(JournalBook.build_index_bbcode(no_entries), JournalBook.END_TEXT)


func test_journal_skips_other_facts() -> void:
	var facts: Dictionary[String, Variant] = {"choice.helped_teto": true, "journal.test_a": "A:\ntext"}
	var entries: Dictionary[String, String] = ExplanationZone.find_journal_entries(facts)
	assert_eq(entries.size(), 1)
	assert_true(entries.has("journal.test_a"))


func test_title_is_first_line_without_colon() -> void:
	assert_eq(ExplanationZone.get_title(TEXT), "WALL JUMP")
	assert_eq(ExplanationZone.get_title("SANCTUARY\nSanity does not drain."), "SANCTUARY")


func test_pages_split_at_page_break_line() -> void:
	var pages: PackedStringArray = ExplanationZone.get_pages("ITEMS\nLeft: bread.\n---\nRight: pile.")
	assert_eq(Array(pages), ["Left: bread.", "Right: pile."])


func test_text_without_page_break_is_one_page() -> void:
	assert_eq(Array(ExplanationZone.get_pages(TEXT)), ["Hold into wall to slide."])
	assert_eq(ExplanationZone.get_pages("CROUCH").size(), 1, "title only")
#endregion


#region Helpers
# shape + player layer ∴ zone passes its own load check
func _add_zone(persistent_id: String) -> ExplanationZone:
	var zone: ExplanationZone = ExplanationZone.new()
	zone.collision_mask = PlayerZone.PLAYER_LAYER
	zone.persistent_id = persistent_id
	zone.group = "movement"
	zone.text = TEXT
	zone.add_child(CollisionShape3D.new())
	add_child_autofree(zone)
	return zone
#endregion
