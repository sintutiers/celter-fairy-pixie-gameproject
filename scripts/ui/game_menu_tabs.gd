# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Journal, mirror + settings tabs of pause menu, keeps last tab.
## Real journal tab is hidden until [constant SaveKeys.REAL_JOURNAL_FACT] is set.
class_name GameMenuTabs
extends TabContainer

# tab title = node name
@onready var _journal: JournalBook = %Memories
@onready var _real_journal: JournalBook = %Journal
@onready var _settings: Control = %Settings


func _ready() -> void:
	current_tab = get_tab_idx_from_control(_settings)
	_update_real_journal_tab()
	# menu stays in tree while game runs ∴ checked on every open
	visibility_changed.connect(_update_real_journal_tab)


## Index when fact_key is ""/not read yet.
func show_journal(fact_key: String) -> void:
	current_tab = get_tab_idx_from_control(_journal)
	_journal.open_entry(fact_key)


func _update_real_journal_tab() -> void:
	set_tab_hidden(get_tab_idx_from_control(_real_journal), not GameState.get_fact(SaveKeys.REAL_JOURNAL_FACT))
