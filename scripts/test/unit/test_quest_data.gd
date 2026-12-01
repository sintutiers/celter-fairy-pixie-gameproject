# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [QuestData] lookup by id.
extends GutTest


#region Fail loudly
func test_unknown_quest_id_errors() -> void:
	assert_null(QuestData.load_quest_by_id("no_such_quest"))
	assert_push_error("no quest 'no_such_quest'")
#endregion
