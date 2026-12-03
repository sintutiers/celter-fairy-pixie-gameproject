# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## New mods popup on Maaack confirmation window: [ModsOptionsMenu] w/ only_new. Main menu opens
## it on start when new/updated mods were found (they start off). Every mod is in Settings > Mods.
class_name ModsWindow
extends ConfirmationPopupWindowPanel

var _is_saved: bool = false

@onready var _mods_menu: ModsOptionsMenu = %ModsOptionsMenu


func _ready() -> void:
	super()
	confirmed.connect(_on_confirmed)
	closed.connect(_on_closed)


func _on_confirmed() -> void:
	_is_saved = true
	_mods_menu.save_choices()


# new mods seen = asked once, closing w/o saving keeps them off + stops asking
func _on_closed() -> void:
	if not _is_saved:
		_mods_menu.save_choices(false)
