# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows pickups, item use, spills + new journal entries briefly > fades.
## @experimental: Placeholder until there is inventory UI.
class_name PickupToast
extends Label

const BOOK_ACTION: StringName = &"book"

## Seconds until faded out.
@export var fade_time: float = 3.0

var _tween: Tween


func _ready() -> void:
	text = ""
	GameState.events.fact_changed.connect(_on_fact_changed)
	# player made its api in _enter_tree, see PlayerSpawner
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api or not api.inventory:
		Log.error("%s: no player with InventoryComponent in scene" % name)
		return
	api.inventory.item_added.connect(_on_item_added)
	api.inventory.add_failed.connect(_on_add_failed)
	api.inventory.item_used.connect(_on_item_used)
	api.inventory.item_spilled.connect(_on_item_spilled)


# entry facts are only set once, see PlayerApi.add_journal_entry + ExplanationZone
func _on_fact_changed(key: String, _value: Variant) -> void:
	if not key.begins_with(SaveKeys.JOURNAL_FACT_PREFIX):
		return
	var title: String = Journal.get_title(Journal.load_journal_text(key))
	if Journal.is_page(key):
		_show_toast_message("new page: %s" % title)
	elif GameState.get_fact(SaveKeys.BOOK_FACT):
		_show_toast_message("memories updated: %s  (%s)" % [title, ControlsList.get_keyboard_key_text(BOOK_ACTION)])


func _on_item_added(item: ItemData, count: int) -> void:
	var amount: String = " x%d" % count if count > 1 else ""
	_show_toast_message("you picked up %s%s" % [item.get_display_label(), amount])


func _on_add_failed(item: ItemData) -> void:
	_show_toast_message("no room for %s" % item.get_display_label())


func _on_item_used(item: ItemData, consumed: bool) -> void:
	var label: String = item.get_display_label()
	var destroyed: String = "\n%s has been destroyed" % label if consumed else ""
	_show_toast_message("you used %s%s" % [label, destroyed])


func _on_item_spilled(item: ItemData) -> void:
	_show_toast_message("you spilled %s, too fast for 1 hand" % item.get_display_label())


func _show_toast_message(message: String) -> void:
	text = message
	modulate.a = 1.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, fade_time)
