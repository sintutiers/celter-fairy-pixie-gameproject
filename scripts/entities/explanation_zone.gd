# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Opens text in [ExplanationPanel] (HUD) when player walks in + marks it read in
## journal as fact [code]journal.<group>.<persistent_id>[/code], see [JournalBook].
## Replaces [Label3D] explanation signs ∵ screen text reads better than text seen at angle.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
## Text is markdown in [code]journal/<group>/<persistent_id>.md[/code] of base mod ([method Journal.get_journal_directory]),
## shown by MarkdownLabel addon. Fact only marks it read, any value counts (old saves hold text).
## Tool script ∴ inspector text reads + writes that file, ∅ else runs in editor.
## Link to other entry: [code][title](group/id)[/code], see [Journal].
@tool
class_name ExplanationZone
extends PlayerZone

## Player entered, panel opens text.
signal player_entered(zone: ExplanationZone)
## Player left, panel stays open but click outside it no longer reopens it.
signal player_exited(zone: ExplanationZone)
## Entry read for first time, not on every entry. Toast says journal updated.
signal journal_written(zone: ExplanationZone)

## How popup opens on walk in, see register_walk_in.
enum WalkInOpen { NONE, PAUSING, OPEN }

## Every zone joins it on enter tree ∴ widgets find all of them in their _ready.
const GROUP: StringName = &"explanation_zones"

## Journal fact key of last zone player walked into, "" before first. J opens journal on it.
static var last_entered_fact_key: String = ""

## Journal entry key, lowercase a-z, 0-9 + _. Unique within level is checked,
## within game is not: same id in 2 levels = 1 entry. Prefix w/ level, e.g. showcase_wall_jump.
## ⚠ Renaming it breaks saves that already hold it.
@export var persistent_id: String = ""
## Journal group: sidebar + index heading, e.g. movement, sanity. Same format as persistent_id.
## ⚠ Renaming it breaks saves that already hold entry.
@export var group: String = "basics"
## Mod whose journal/ folder holds entry, base game by default.
@export var journal_mod: String = ModLoader.DEFAULT_NAMESPACE
## Walk ins that open popup by itself (saved), later ones only w/ [constant ExplanationPanel.TOGGLE_ACTION].
@export var auto_open_limit: int = 1
## Markdown of journal file, not saved in scene. In editor inspector reads + writes file,
## in game loaded in _ready. First line [code]# title[/code], rest = pages split by line [constant Journal.PAGE_BREAK].
## ⚠ Changing group/persistent_id doesnt move file, inspector then shows new (empty) one.
@export_multiline var text: String:
	get:
		# file every time ∴ zed/obsidian edits show up too
		if Engine.is_editor_hint():
			return FileAccess.get_file_as_string(_get_journal_file_path())
		return _text
	set(value):
		if Engine.is_editor_hint():
			_write_journal_file(value)
		else:
			_text = value

var _text: String = ""


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	super()
	GameState.check_persistent_id(self, persistent_id)
	if persistent_id == "":
		Log.error("%s: needs persistent_id, it is journal fact key" % name)
	if not SaveKeys.is_valid_id(group):
		Log.error("%s: group \"%s\" must be lowercase a-z, 0-9 + _, it is part of journal fact key" % [name, group])
	text = Journal.load_journal_text(get_journal_fact_key())


# text lives in journal file ∴ inspector only, not in .tscn
func _validate_property(property: Dictionary) -> void:
	if property.name == "text":
		property.usage &= ~PROPERTY_USAGE_STORAGE


## Fact that marks this zones entry read: [code]journal.<journal_mod>:<group>.<persistent_id>[/code].
func get_journal_fact_key() -> String:
	return "%s%s:%s.%s" % [SaveKeys.JOURNAL_FACT_PREFIX, journal_mod, group, persistent_id]


## Fact counting walk ins that opened popup by itself, see auto_open_limit.
func get_auto_open_fact_key() -> String:
	return SaveKeys.AUTO_OPENS_FACT % persistent_id


## Times popup opened by itself for this zone, saved. 0 w/o game state.
func get_auto_open_count() -> int:
	return GameState.get_fact(get_auto_open_fact_key(), 0)


## Counts 1 more popup that opened by itself. ∅ w/o game state.
func add_auto_open_count() -> void:
	if GameState.has_game_state():
		GameState.set_fact(get_auto_open_fact_key(), get_auto_open_count() + 1)


## Decides + counts how popup opens for this walk in. is_auto_open_on = Auto Explanations
## option ([method GameSettings.has_auto_explanations]). PAUSING = first auto open (game pauses
## while reading), OPEN = later ones up to auto_open_limit, NONE after that/option off.
func register_walk_in(is_auto_open_on: bool) -> WalkInOpen:
	var count: int = get_auto_open_count()
	if not is_auto_open_on or count >= auto_open_limit:
		return WalkInOpen.NONE
	add_auto_open_count()
	return WalkInOpen.PAUSING if count == 0 else WalkInOpen.OPEN


func _write_journal_file(journal_text: String) -> void:
	# editor also sets it on script reload (back from parse error w/ "") ∴ "" never overwrites + same text ∅ write
	if journal_text == "" or journal_text == text:
		return
	if not SaveKeys.is_valid_id(persistent_id) or not SaveKeys.is_valid_id(group):
		Log.error("%s: set valid group + persistent_id first, they name journal file" % name)
		return
	var path: String = _get_journal_file_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		Log.error("%s: cant write %s (%s)" % [name, path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(journal_text)


func _get_journal_file_path() -> String:
	return Journal.get_journal_file_path(get_journal_fact_key())


func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
	last_entered_fact_key = get_journal_fact_key()
	# only first time ∵ set_fact writes save file every call
	if GameState.has_game_state() and GameState.get_fact(get_journal_fact_key(), null) == null:
		GameState.set_fact(get_journal_fact_key())
		journal_written.emit(self)
	player_entered.emit(self)


func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	player_exited.emit(self)
