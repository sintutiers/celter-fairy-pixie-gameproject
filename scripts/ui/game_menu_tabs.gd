# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Journal + settings tabs inside pause menu ∴ 1 menu for both, see pause_menu.gd.
## Starts on settings, after that keeps last tab. J opens journal tab via show_journal.
## Journal tab = real journal, hidden until [constant SaveKeys.REAL_JOURNAL_FACT] is set.
class_name GameMenuTabs
extends TabContainer

# tab title = node name ∴ journal tab is called Memories, see journal_book.gd
@onready var _journal: JournalBook = %Memories
@onready var _real_journal: JournalBook = %Journal
@onready var _settings: Control = %Settings


func _ready() -> void:
	current_tab = get_tab_idx_from_control(_settings)
	_update_real_journal_tab()
	# menu stays in tree while game runs ∴ found mid game shows on next open
	visibility_changed.connect(_update_real_journal_tab)


## Switches to journal tab on entry w/ fact_key, index when "" or not read yet.
func show_journal(fact_key: String) -> void:
	current_tab = get_tab_idx_from_control(_journal)
	_journal.open_entry(fact_key)


func _update_real_journal_tab() -> void:
	set_tab_hidden(get_tab_idx_from_control(_real_journal), not GameState.get_fact(SaveKeys.REAL_JOURNAL_FACT))
