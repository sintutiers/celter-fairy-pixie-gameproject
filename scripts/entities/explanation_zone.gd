# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Opens journal entry in [ExplanationPanel] when player walks in + marks it read, see [Journal].
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
## Tool script only ∵ inspector text reads + writes journal file.
@tool
class_name ExplanationZone
extends PlayerZone

signal player_entered(zone: ExplanationZone)
## Panel stays open but click outside it no longer reopens it.
signal player_exited(zone: ExplanationZone)

enum WalkInOpen { NONE, PAUSING, OPEN }

const GROUP: StringName = &"explanation_zones"

## "" before first one. J opens journal on it.
static var last_entered_fact_key: String = ""

## File name of entry w/o .md. Same id in 2 levels = 1 entry ∴ prefix w/ level, e.g. showcase_wall_jump.
## ⚠ Renaming it breaks saves that already hold it.
@export var persistent_id: String = ""
## Mod whose journal/ folder holds entry.
@export var journal_mod: String = ModLoader.DEFAULT_NAMESPACE
## Walk ins that open popup by itself, later ones only w/ [constant ExplanationPanel.TOGGLE_ACTION].
@export var auto_open_limit: int = 1
## Whole journal file in editor, w/o frontmatter in game. Not saved in scene.
## ⚠ Changing persistent_id doesnt rename file, inspector shows new (empty) one after.
@export_multiline var text: String:
	get:
		# file every time ∴ zed/obsidian edits show up too
		if Engine.is_editor_hint():
			var path: String = Journal.get_journal_file_path(get_journal_fact_key())
			return FileAccess.get_file_as_string(path) if path != "" else ""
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
	text = Journal.load_journal_text(get_journal_fact_key())


# inspector only, not in .tscn
func _validate_property(property: Dictionary) -> void:
	if property.name == "text":
		property.usage &= ~PROPERTY_USAGE_STORAGE


## Set = entry read.
func get_journal_fact_key() -> String:
	return "%s%s:%s" % [SaveKeys.JOURNAL_FACT_PREFIX, journal_mod, persistent_id]


func get_auto_open_fact_key() -> String:
	return SaveKeys.AUTO_OPENS_FACT % persistent_id


## 0 w/o game state.
func get_auto_open_count() -> int:
	return GameState.get_fact(get_auto_open_fact_key(), 0)


## ∅ w/o game state.
func add_auto_open_count() -> void:
	if GameState.has_game_state():
		GameState.set_fact(get_auto_open_fact_key(), get_auto_open_count() + 1)


## Counts too when popup opens. is_auto_open_on = Auto Explanations option.
## PAUSING = first time, OPEN = later ones up to auto_open_limit, NONE after that/option off.
func register_walk_in(is_auto_open_on: bool) -> WalkInOpen:
	var count: int = get_auto_open_count()
	if not is_auto_open_on or count >= auto_open_limit:
		return WalkInOpen.NONE
	add_auto_open_count()
	return WalkInOpen.PAUSING if count == 0 else WalkInOpen.OPEN


func _write_journal_file(journal_text: String) -> void:
	# editor also sets it on script reload, w/ "" after parse error ∴ "" never overwrites
	if journal_text == "" or journal_text == text:
		return
	if not SaveKeys.is_valid_id(persistent_id):
		Log.error("%s: set valid persistent_id first, it names journal file" % name)
		return
	var path: String = Journal.get_journal_file_path(get_journal_fact_key())
	if path == "":
		path = "%s%s.md" % [Journal.get_journal_directory(journal_mod), persistent_id]
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		Log.error("%s: cant write %s (%s)" % [name, path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(journal_text)


func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
	last_entered_fact_key = get_journal_fact_key()
	# once ∵ set_fact writes save file every call
	if GameState.has_game_state() and GameState.get_fact(get_journal_fact_key(), null) == null:
		GameState.set_fact(get_journal_fact_key())
	player_entered.emit(self)


func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	player_exited.emit(self)
