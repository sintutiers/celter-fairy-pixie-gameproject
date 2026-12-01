# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ItemData] lookup by id.
extends GutTest


#region Fail loudly
func test_unknown_item_id_errors() -> void:
	assert_null(ItemData.load_item_by_id("no_such_item"))
	assert_push_error("no item 'no_such_item'")
#endregion
