# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Journal tab of pause menu, shown to player as Memories: every [ExplanationZone] text player read, by group.
## Memories ≠ journal book in world (dialogue journal_book): memories are flakey, not to be trusted.
## Sidebar: index + groups w/ their entries. Index page lists same as links, click opens entry.
## Entry: title + pages. < >, left/right keys turn pages, past last page = next entry,
## last page of journal says [constant END_TEXT].
## Entries are markdown files ([constant ExplanationZone.JOURNAL_DIR]), shown by MarkdownLabel addon.
## Links between entries [code][title](group/id)[/code] = same as index links, see
## [method ExplanationZone.get_journal_fact_key_from_link].
## ⚠ Functionality must still change to fit Memories (lies/fades at low sanity?), now it only got new name.
## @experimental: Placeholder look, FDD journal questions (lies at low sanity) still open.
class_name JournalBook
extends HBoxContainer

## Title of index page.
const INDEX_TITLE: String = "Index"
## Shown on last page of journal.
const END_TEXT: String = "end of memories"

# fact key > text, read order
var _entries: Dictionary[String, String] = {}
# -1 = index
var _entry_index: int = -1
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0

@onready var _sidebar: VBoxContainer = %Sidebar
@onready var _title_label: Label = %Title
@onready var _text_label: MarkdownLabel = %Text
@onready var _page_label: Label = %Page
@onready var _previous_button: Button = %Previous
@onready var _next_button: Button = %Next


func _ready() -> void:
	_text_label.unhandled_link_clicked.connect(_on_text_link_clicked)
	_previous_button.pressed.connect(_turn_page.bind(-1))
	_next_button.pressed.connect(_turn_page.bind(1))
	visibility_changed.connect(_on_visibility_changed)
	_reload_entries()
	_show_index()


# _input ∵ focused sidebar button would turn left/right into focus moves
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_turn_page(1)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_turn_page(-1)
	else:
		return
	get_viewport().set_input_as_handled()


## Opens entry w/ journal [param fact_key], index when it is not in journal.
func open_entry(fact_key: String) -> void:
	_reload_entries()
	var keys: Array = _entries.keys()
	var index: int = keys.find(fact_key)
	if index == -1:
		_show_index()
	else:
		_show_entry(index, 0)


## Index page as markdown: per group a heading + one link /entry.
static func build_index_markdown(entries: Dictionary[String, String]) -> String:
	if entries.is_empty():
		return "nothing written yet\n\n" + END_TEXT
	var lines: PackedStringArray = PackedStringArray()
	var groups: Dictionary[String, PackedStringArray] = _group_fact_keys(entries)
	for group: String in groups:
		lines.append("**%s**" % group.capitalize())
		for fact_key: String in groups[group]:
			lines.append("- [%s](%s)" % [ExplanationZone.get_title(entries[fact_key]), ExplanationZone.get_journal_link(fact_key)])
		lines.append("")
	return "\n".join(lines)


# group > fact keys, both in read order
static func _group_fact_keys(entries: Dictionary[String, String]) -> Dictionary[String, PackedStringArray]:
	var groups: Dictionary[String, PackedStringArray] = {}
	for fact_key: String in entries:
		var group: String = ExplanationZone.get_group_from_fact_key(fact_key)
		if not groups.has(group):
			groups[group] = PackedStringArray()
		groups[group].append(fact_key)
	return groups


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	# new entries since last open, page stays
	_reload_entries()
	if _entry_index == -1:
		_show_index()


# links MarkdownLabel doesnt open itself (no url/header anchor) = entry links
func _on_text_link_clicked(meta: Variant) -> void:
	open_entry(ExplanationZone.get_journal_fact_key_from_link(str(meta)))


func _reload_entries() -> void:
	_entries = ExplanationZone.find_journal_entries(GameState.get_all_facts())
	for child: Node in _sidebar.get_children():
		child.queue_free()
	_add_sidebar_button(INDEX_TITLE, _show_index)
	var keys: Array = _entries.keys()
	var groups: Dictionary[String, PackedStringArray] = _group_fact_keys(_entries)
	for group: String in groups:
		var heading: Label = Label.new()
		heading.text = group.capitalize()
		_sidebar.add_child(heading)
		for fact_key: String in groups[group]:
			_add_sidebar_button(ExplanationZone.get_title(_entries[fact_key]), _show_entry.bind(keys.find(fact_key), 0))


func _add_sidebar_button(label: String, on_pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(on_pressed)
	_sidebar.add_child(button)


func _show_index() -> void:
	_entry_index = -1
	_pages = PackedStringArray([build_index_markdown(_entries)])
	_title_label.text = INDEX_TITLE
	_show_page(0)


func _show_entry(entry_index: int, page_index: int) -> void:
	var entry_text: String = _entries.values()[entry_index]
	_entry_index = entry_index
	_pages = ExplanationZone.get_pages(entry_text)
	_title_label.text = ExplanationZone.get_title(entry_text)
	# -1 = last page, coming back from next entry
	_show_page(_pages.size() - 1 if page_index < 0 else page_index)


# book order: index > entry 1 pages > entry 2 pages > ..
func _turn_page(step: int) -> void:
	var page_index: int = _page_index + step
	if page_index >= 0 and page_index < _pages.size():
		_show_page(page_index)
	elif step > 0 and _entry_index < _entries.size() - 1:
		_show_entry(_entry_index + 1, 0)
	elif step < 0 and _entry_index > 0:
		_show_entry(_entry_index - 1, -1)
	elif step < 0 and _entry_index == 0:
		_show_index()


func _show_page(page_index: int) -> void:
	_page_index = page_index
	_text_label.markdown_text = _pages[page_index]
	var is_journal_end: bool = _entry_index == _entries.size() - 1 and page_index == _pages.size() - 1
	_page_label.text = "%d / %d" % [page_index + 1, _pages.size()]
	if is_journal_end:
		_page_label.text += "   " + END_TEXT
	_previous_button.disabled = _entry_index == -1 and page_index == 0
	_next_button.disabled = is_journal_end or (_entry_index == -1 and _entries.is_empty())
