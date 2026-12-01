# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Runs [ContentChecks] as tests. They also run on every editor start through [code]DebugCommands[/code],
## but only print there ∴ here broken .dialogue, .tres + journal .md fail CI.
## Each problem is own error above failed assert, w/ file + line.
extends GutTest


#region Tests
func test_dialogue_files_have_known_ids_closed_conditions_and_prefixed_facts() -> void:
	assert_eq(ContentChecks.check_dialogue_files(), 0, "problems in .dialogue files, see errors")


func test_item_and_quest_files_are_valid() -> void:
	assert_eq(ContentChecks.check_content_files(), 0, "problems in item/quest .tres, see errors")


func test_journal_files_have_title_and_working_links() -> void:
	assert_eq(ContentChecks.check_journal_files(), 0, "problems in journal .md, see errors")


func test_nothing_used_is_in_archive() -> void:
	assert_eq(ContentChecks.check_archive_use(), 0, "files used from archive folder, see errors")
#endregion
