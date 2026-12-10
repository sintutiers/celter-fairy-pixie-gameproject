# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [Journal] views of 1 entry: true (w/ lore), written (popup) + memory (lies + shuffled letters),
## title + pages, frontmatter, fact key/link/file mapping + [JournalBook] index.
extends GutTest

const TEXT: String = "# IRON\nIron {burns|soothes} them.\n> [!lore] old law\n> fairies cant cross it\nkeep it.\n---\n> [!lore]\n> only lore here"
const WALL_JUMP_TEXT: String = "# WALL JUMP:\nHold into wall to slide."
# real showcase entry ∵ text lives in journal/ of base mod
const FACT_KEY: String = "journal.base:showcase_wall_jump"


#region Tests
func test_lore_only_in_true_text() -> void:
	assert_string_contains(Journal.get_true_text(TEXT), "fairies cant cross it")
	assert_false(Journal.get_written_text(TEXT).contains("fairies"), "written text has ∅ lore")
	assert_false(Journal.get_memory_text(TEXT, "seed", true, 0.0).contains("fairies"), "memory has ∅ lore")


func test_markers_show_true_side_unless_memory_lies() -> void:
	assert_string_contains(Journal.get_written_text(TEXT), "Iron burns them.")
	assert_string_contains(Journal.get_memory_text(TEXT, "seed", false, 0.0), "Iron burns them.")
	assert_string_contains(Journal.get_memory_text(TEXT, "seed", true, 0.0), "Iron soothes them.")


func test_lore_only_page_is_left_out() -> void:
	assert_eq(Journal.get_pages(Journal.get_written_text(TEXT)).size(), 1)
	assert_eq(Journal.get_pages(Journal.get_true_text(TEXT)).size(), 2)


func test_distortion_is_same_for_same_seed() -> void:
	var text: String = "# T\nremember every single word here"
	assert_eq(Journal.get_memory_text(text, "a.0", false, 0.5), Journal.get_memory_text(text, "a.0", false, 0.5))


func test_distortion_keeps_word_ends_and_links() -> void:
	var memory: String = Journal.get_memory_text("# T\nremember [jump](jump) this.", "a.0", false, 1.0)
	var tokens: PackedStringArray = memory.get_slice("\n", 1).split(" ")
	assert_eq(tokens[0].length(), "remember".length())
	assert_string_starts_with(tokens[0], "r")
	# GUT ends_with uses find ∴ fails when search also shows up earlier
	assert_eq(tokens[0].right(1), "r")
	assert_eq(tokens[1], "[jump](jump)", "link untouched")
	assert_string_ends_with(tokens[2], "s.", "punctuation stays after last letter")


func test_title_is_first_line_without_hash_and_colon() -> void:
	assert_eq(Journal.get_title(WALL_JUMP_TEXT), "WALL JUMP")
	assert_eq(Journal.get_title("# SANCTUARY\nSanity does not drain."), "SANCTUARY")


func test_pages_split_at_page_break_line() -> void:
	var pages: PackedStringArray = Journal.get_pages("# ITEMS\nLeft: bread.\n---\nRight: pile.")
	assert_eq(Array(pages), ["Left: bread.", "Right: pile."])


func test_text_without_page_break_is_one_page() -> void:
	assert_eq(Array(Journal.get_pages(WALL_JUMP_TEXT)), ["Hold into wall to slide."])
	assert_eq(Journal.get_pages("# CROUCH").size(), 1, "title only")


func test_frontmatter_is_read_and_removed() -> void:
	var file_text: String = "---\ngroup: movement\n---\n# JUMP\nhop\n---\npage 2"
	assert_eq(Journal.get_frontmatter(file_text).get("group"), "movement")
	assert_eq(Journal.remove_frontmatter(file_text), "# JUMP\nhop\n---\npage 2", "page break later stays")
	assert_eq(Journal.remove_frontmatter(WALL_JUMP_TEXT), WALL_JUMP_TEXT, "w/o frontmatter untouched")
	assert_true(Journal.get_frontmatter(WALL_JUMP_TEXT).is_empty())


func test_group_comes_from_frontmatter() -> void:
	assert_eq(Journal.get_group(FACT_KEY), "movement")
	assert_eq(Journal.get_group("journal.base:no_such_entry"), Journal.UNGROUPED)


func test_only_pages_group_is_real_journal() -> void:
	assert_true(Journal.is_page("journal.base:forest_log"))
	assert_false(Journal.is_page(FACT_KEY))


func test_link_and_fact_key_and_file_match() -> void:
	assert_eq(Journal.get_journal_fact_key_from_link("a"), "journal.base:a")
	assert_eq(Journal.get_journal_fact_key_from_link("other:a"), "journal.other:a")
	assert_eq(Journal.get_journal_link("journal.base:a"), "a", "base game stays bare")
	assert_eq(Journal.get_journal_link("journal.other:a"), "other:a")
	assert_eq(Journal.get_journal_file_path(FACT_KEY), Journal.get_journal_directory() + "showcase_wall_jump.md")
	assert_eq(Journal.get_journal_file_path("journal.base:no_such_entry"), "")


func test_journal_skips_other_facts_and_any_value_counts_as_read() -> void:
	# old saves hold entry text as value, new ones true
	var facts: Dictionary[String, Variant] = {"choice.helped_teto": true, FACT_KEY: "old saved text"}
	var entries: Dictionary[String, String] = Journal.find_journal_entries(facts)
	assert_eq(entries.size(), 1)
	assert_eq(entries.get(FACT_KEY), Journal.load_journal_text(FACT_KEY))


# real entries ∵ group comes from their frontmatter
func test_index_links_every_entry_under_its_group() -> void:
	var entries: Dictionary[String, String] = {"journal.base:showcase_jump": "# JUMP:\nhop", "journal.base:showcase_drain": "# DRAIN\nslow"}
	var index: String = JournalBook.build_index_markdown(entries)
	assert_string_contains(index, "**Movement**")
	assert_string_contains(index, "**Sanity**")
	assert_string_contains(index, "- [JUMP](showcase_jump)")
	assert_string_contains(index, "- [DRAIN](showcase_drain)")


func test_empty_index_says_end_of_journal() -> void:
	var no_entries: Dictionary[String, String] = {}
	assert_string_contains(JournalBook.build_index_markdown(no_entries), JournalBook.END_TEXT)
#endregion
