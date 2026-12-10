# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Journal tab of pause menu, shown to player as Memories: every [ExplanationZone] text player read, by group.
## Memories ≠ journal book in world (dialogue journal_book): memories are flakey, not to be trusted.
## Sidebar: index + groups w/ their entries. Index page lists same as links, click opens entry.
## Entry: title + pages. < >, left/right keys turn pages, past last page = next entry,
## last page of journal says END_TEXT.
## Entries are markdown files ([method Journal.get_journal_directory]), shown by MarkdownLabel addon,
## grouped by group in their frontmatter. Links between entries [code][title](id)[/code] = same as index links, see
## [method Journal.get_journal_fact_key_from_link].
## Shows what player remembers ([method Journal.get_memory_text]) at current sanity zone: ∅ lore,
## lies at/below lying_zone, shuffled letters /distortion_per_zone. Same zone = same text.
## While console [code]explain[/code] is on it shows true journal w/ lore instead ([method Journal.get_true_text]).
## is_real_journal = real journal tab (hidden until found, see [GameMenuTabs]): only torn pages
## ([constant Journal.PAGES_GROUP]), always true text. Memories tab = every other entry.
## @experimental: Placeholder look, FDD journal questions (lies at low sanity) still open.
class_name JournalBook
extends HBoxContainer

const INDEX_TITLE: String = "Index"
## Shown on last page of journal.
const END_TEXT: String = "end of memories"

## On = only torn pages, true text w/ lore at every sanity ([method Journal.get_true_text]). Off = every other entry.
@export var is_real_journal: bool = false
## Shown on last page.
@export var end_text: String = END_TEXT
## Sanity zone ([member SanityComponent.zone]) at/below which [code]{true|memory}[/code] markers show memory side.
@export var lying_zone: int = 2
## Chance /word that its letters get shuffled, index = zone, 0 = lowest.
## Needs [member SanityComponent.thresholds] size + 1 entries.
@export var distortion_per_zone: PackedFloat32Array = PackedFloat32Array([0.15, 0.0, 0.0, 0.0])

# ∅ = no player w/ sanity ∴ memories show written text
var _sanity: SanityComponent
var _has_distortion_per_zone: bool = false
# fact key > shown text, read order
var _entries: Dictionary[String, String] = {}
# -1 = index
var _entry_index: int = -1
var _pages: PackedStringArray = PackedStringArray()
var _page_index: int = 0

@onready var _sidebar: VBoxContainer = %Sidebar
@onready var _page_view: PageView = %PageView


func _ready() -> void:
	_page_view.text_label.unhandled_link_clicked.connect(_on_text_link_clicked)
	_page_view.previous_button.pressed.connect(_turn_page.bind(-1))
	_page_view.next_button.pressed.connect(_turn_page.bind(1))
	visibility_changed.connect(_on_visibility_changed)
	_reload_entries()
	_show_index()


func _find_player_sanity() -> void:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	_sanity = api.sanity if api else null
	if _sanity:
		_has_distortion_per_zone = _sanity.has_one_value_per_zone(distortion_per_zone.size(), self, "distortion_per_zone")
	else:
		Log.error("%s: no player w/ SanityComponent, memories show written text" % name)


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


## Opens entry w/ journal fact_key, index when it is not in journal.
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
			lines.append("- [%s](%s)" % [Journal.get_title(entries[fact_key]), Journal.get_journal_link(fact_key)])
		lines.append("")
	return "\n".join(lines)


# group > fact keys, both in read order
static func _group_fact_keys(entries: Dictionary[String, String]) -> Dictionary[String, PackedStringArray]:
	var groups: Dictionary[String, PackedStringArray] = {}
	for fact_key: String in entries:
		var group: String = Journal.get_group(fact_key)
		if not groups.has(group):
			groups[group] = PackedStringArray()
		groups[group].append(fact_key)
	return groups


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	# pause menu is ready before level spawns player ∴ looked up on first open
	if not _sanity:
		_find_player_sanity()
	# new entries since last open, page stays
	_reload_entries()
	# sanity zone may have changed since last open ∴ shown entry is rebuilt too
	if _entry_index == -1:
		_show_index()
	else:
		_show_entry(_entry_index, _page_index)


# links MarkdownLabel doesnt open itself (no url/header anchor) = entry links
func _on_text_link_clicked(meta: Variant) -> void:
	open_entry(Journal.get_journal_fact_key_from_link(str(meta)))


func _reload_entries() -> void:
	_entries = {}
	var found: Dictionary[String, String] = Journal.find_journal_entries(GameState.get_all_facts())
	for fact_key: String in found:
		if Journal.is_page(fact_key) == is_real_journal:
			_entries[fact_key] = _get_shown_journal_text(fact_key, found[fact_key])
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
			_add_sidebar_button(Journal.get_title(_entries[fact_key]), _show_entry.bind(keys.find(fact_key), 0))


func _add_sidebar_button(label: String, on_pressed: Callable) -> void:
	var button: Button = Button.new()
	button.text = label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(on_pressed)
	_sidebar.add_child(button)


func _show_index() -> void:
	_entry_index = -1
	_pages = PackedStringArray([build_index_markdown(_entries)])
	_page_view.title_label.text = INDEX_TITLE
	_show_page(0)


func _show_entry(entry_index: int, page_index: int) -> void:
	var entry_text: String = _entries.values()[entry_index]
	_entry_index = entry_index
	_pages = Journal.get_pages(entry_text)
	_page_view.title_label.text = Journal.get_title(entry_text)
	# -1 = last page, coming back from next entry. Rebuilt entry can have fewer pages
	_show_page(_pages.size() - 1 if page_index < 0 else mini(page_index, _pages.size() - 1))


# memories at current sanity zone, explain (console) shows true journal w/ lore
func _get_shown_journal_text(fact_key: String, journal_text: String) -> String:
	if is_real_journal or DebugCommands.is_explaining:
		return Journal.get_true_text(journal_text)
	if not _sanity:
		return Journal.get_written_text(journal_text)
	var zone: int = _sanity.zone
	var distortion: float = distortion_per_zone[zone] if _has_distortion_per_zone else 0.0
	return Journal.get_memory_text(journal_text, "%s.%d" % [fact_key, zone], zone <= lying_zone, distortion)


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
	var is_journal_end: bool = _entry_index == _entries.size() - 1 and page_index == _pages.size() - 1
	_page_view.show_page(_pages[page_index], page_index, _pages.size())
	if is_journal_end:
		_page_view.page_label.text += "   " + end_text
	_page_view.previous_button.disabled = _entry_index == -1 and page_index == 0
	_page_view.next_button.disabled = is_journal_end or (_entry_index == -1 and _entries.is_empty())
