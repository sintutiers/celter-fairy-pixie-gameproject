# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Journal: text of every [ExplanationZone] player was in, read from facts
## [code]journal.*[/code] ∴ it is saved + works across levels. [constant TOGGLE_ACTION]
## opens/closes it, click title shows all its pages. HUD widget, works alone.
## @experimental: Minimal answer to FDD Map + Journal, look + low sanity lies still open.
class_name JournalList
extends PanelContainer

## Opens/closes journal.
const TOGGLE_ACTION: StringName = &"journal"

@onready var _titles: ItemList = %Titles
@onready var _title_label: Label = %Title
@onready var _text_label: Label = %Text
@onready var _hint_label: Label = %Hint


func _ready() -> void:
	hide()
	_titles.item_selected.connect(_on_title_selected)
	if not InputMap.has_action(TOGGLE_ACTION):
		Log.error("%s: no input action '%s', journal never opens" % [name, TOGGLE_ACTION])
		return
	var event: InputEvent = InputEventHelper.get_action_device_event(TOGGLE_ACTION, InputEventHelper.DEVICE_KEYBOARD)
	_hint_label.text = "%s: close" % InputEventHelper.get_text(event)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(TOGGLE_ACTION):
		return
	visible = not visible
	if visible:
		_fill_titles()
	get_viewport().set_input_as_handled()


## Fact key > entry text of every journal fact in [param facts].
static func find_journal_entries(facts: Dictionary[String, Variant]) -> Dictionary[String, String]:
	var entries: Dictionary[String, String] = {}
	for key: String in facts:
		if not key.begins_with(ExplanationZone.JOURNAL_FACT_PREFIX):
			continue
		if facts[key] is String:
			entries[key] = facts[key]
		else:
			Log.error("fact %s is %s, journal entry must be text" % [key, type_string(typeof(facts[key]))])
	return entries


func _fill_titles() -> void:
	_titles.clear()
	var entries: Dictionary[String, String] = find_journal_entries(GameState.get_all_facts())
	_title_label.text = ""
	_text_label.text = "nothing written yet" if entries.is_empty() else ""
	for key: String in entries:
		var index: int = _titles.add_item(ExplanationZone.get_title(entries[key]))
		_titles.set_item_metadata(index, entries[key])


func _on_title_selected(index: int) -> void:
	var entry_text: String = _titles.get_item_metadata(index)
	_title_label.text = ExplanationZone.get_title(entry_text)
	_text_label.text = "\n\n".join(ExplanationZone.get_pages(entry_text))
