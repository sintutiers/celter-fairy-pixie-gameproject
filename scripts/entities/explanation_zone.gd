# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Opens [member text] in [ExplanationPanel] (HUD) when player walks in + writes it
## into journal as fact [code]journal.<group>.<persistent_id>[/code], see [JournalBook].
## Replaces [Label3D] explanation signs ∵ screen text reads better than text seen at angle.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
## Text lives here for now. Later: content/journal/<group>/<id>.md (markdown), zone
## only names entry + fact only marks it read, see [JournalBook].
class_name ExplanationZone
extends PlayerZone

## Player entered, panel opens [member text].
signal player_entered(zone: ExplanationZone)
## Player left, panel stays open but click outside it no longer reopens it.
signal player_exited(zone: ExplanationZone)
## Journal fact got new/changed text, not on every entry. Toast says journal updated.
signal journal_written(zone: ExplanationZone)

## How popup opens on walk in, see [method register_walk_in].
enum WalkInOpen { NONE, PAUSING, OPEN }

## Every zone joins it on enter tree ∴ widgets find all of them in their _ready.
const GROUP: StringName = &"explanation_zones"
## Journal fact key = prefix + [member persistent_id].
const JOURNAL_FACT_PREFIX: String = "journal."
## Line in [member text] that starts new page.
const PAGE_BREAK: String = "---"
## Group of journal facts w/o group (saves from before groups).
const UNGROUPED: String = "other"
## Fact ids + group ids: lowercase a-z, 0-9 + _.
const ID_PATTERN: String = "^[a-z0-9_]+$"

## Journal fact key of last zone player walked into, "" before first. J opens journal on it.
static var last_entered_fact_key: String = ""

## Journal entry key, lowercase a-z, 0-9 + _. Unique within level is checked,
## within game is not: same id in 2 levels = 1 entry. Prefix w/ level, e.g. showcase_wall_jump.
## ⚠ Renaming it breaks saves that already hold it.
@export var persistent_id: String = ""
## Journal group: sidebar + index heading, e.g. movement, sanity. Same format as [member persistent_id].
## ⚠ Renaming it breaks saves that already hold entry.
@export var group: String = "basics"
## First line = title, rest = pages split by line [constant PAGE_BREAK].
@export_multiline var text: String = ""
## Walk ins that open popup by itself (saved), later ones only w/ [constant ExplanationPanel.TOGGLE_ACTION].
@export var auto_open_limit: int = 2


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	super()
	GameState.check_persistent_id_is_unique(self, persistent_id)
	var id_pattern: RegEx = RegEx.create_from_string(ID_PATTERN)
	if not id_pattern.search(persistent_id):
		Log.error("%s: persistent_id \"%s\" must be lowercase a-z, 0-9 + _, it is journal fact key" % [name, persistent_id])
	if not id_pattern.search(group):
		Log.error("%s: group \"%s\" must be lowercase a-z, 0-9 + _, it is part of journal fact key" % [name, group])
	if text == "":
		Log.error("%s: no text, panel shows empty box" % name)


## Fact this zone writes its [member text] into.
func get_journal_fact_key() -> String:
	return "%s%s.%s" % [JOURNAL_FACT_PREFIX, group, persistent_id]


## Fact counting walk ins that opened popup by itself, see [member auto_open_limit].
func get_auto_open_fact_key() -> String:
	return "explanation.%s_auto_opens" % persistent_id


## Times popup opened by itself for this zone, saved. 0 w/o game state.
func get_auto_open_count() -> int:
	return GameState.get_fact(get_auto_open_fact_key(), 0)


## Counts 1 more popup that opened by itself. ∅ w/o game state.
func add_auto_open_count() -> void:
	if GameState.has_game_state():
		GameState.set_fact(get_auto_open_fact_key(), get_auto_open_count() + 1)


## Decides + counts how popup opens for this walk in. [param is_auto_open_on] = Auto Explanations
## option ([method GameSettings.has_auto_explanations]). PAUSING = first auto open (game pauses
## while reading), OPEN = later ones up to [member auto_open_limit], NONE after that/option off.
func register_walk_in(is_auto_open_on: bool) -> WalkInOpen:
	var count: int = get_auto_open_count()
	if not is_auto_open_on or count >= auto_open_limit:
		return WalkInOpen.NONE
	add_auto_open_count()
	return WalkInOpen.PAUSING if count == 0 else WalkInOpen.OPEN


## Group part of journal [param fact_key], [constant UNGROUPED] for keys from before groups.
static func get_group_from_fact_key(fact_key: String) -> String:
	if fact_key.get_slice_count(".") < 3:
		return UNGROUPED
	return fact_key.get_slice(".", 1)


## First line of [param zone_text] w/o trailing ":", sign texts start w/ "WALL JUMP:" etc.
static func get_title(zone_text: String) -> String:
	return zone_text.get_slice("\n", 0).strip_edges().trim_suffix(":")


## Text after title, split at every line [constant PAGE_BREAK]. Always >= 1 page.
static func get_pages(zone_text: String) -> PackedStringArray:
	var body: String = zone_text.substr(zone_text.get_slice("\n", 0).length() + 1)
	var pages: PackedStringArray = PackedStringArray()
	for page: String in ("\n" + body + "\n").split("\n%s\n" % PAGE_BREAK):
		pages.append(page.strip_edges())
	return pages


## Fact key > text of every journal entry in [param facts], in order they were read.
static func find_journal_entries(facts: Dictionary[String, Variant]) -> Dictionary[String, String]:
	var entries: Dictionary[String, String] = {}
	for key: String in facts:
		if not key.begins_with(JOURNAL_FACT_PREFIX):
			continue
		if facts[key] is String:
			entries[key] = facts[key]
		else:
			Log.error("fact %s is %s, journal entry must be text" % [key, type_string(typeof(facts[key]))])
	return entries


func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
	last_entered_fact_key = get_journal_fact_key()
	# only on change ∵ set_fact writes save file every call
	if GameState.has_game_state() and GameState.get_fact(get_journal_fact_key(), "") != text:
		GameState.set_fact(get_journal_fact_key(), text)
		journal_written.emit(self)
	player_entered.emit(self)


func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	player_exited.emit(self)
