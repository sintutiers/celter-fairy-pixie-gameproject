# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Saved game data, accessed through static helpers.
## One save, held in memory + written as JSON to save_path by save.
## New field needs default here + line in to_dictionary + from_dictionary.
## Changing what saved data means (renamed fact key, reordered quest stages, new key format)
## needs bump of SAVE_VERSION + step in _migrate_save_to_current_version, else old saves break.
class_name GameState
extends RefCounted

## Version this game writes. Older saves are migrated on load.
const SAVE_VERSION: int = 6

## Extra instance for multiplayer testing passes [code]--save=<name>[/code] after
## [code]--[/code] + gets its own file ∵ all editor instances share user://.
static var save_path: String = _get_save_path()
static var events: GameStateEvents = GameStateEvents.new()

static var _current: GameState

## Level scene uid to [LevelState].
var level_states: Dictionary[String, LevelState] = { }
## Carried items, item id to count. Written by [InventoryComponent].
var inventory: Dictionary[String, int] = { }
## False until [SanityComponent] first mirrored sanity, see get_saved_sanity.
var has_sanity: bool = false
var sanity: float = 0.0
## Story state that outlives level, see get_fact.
var facts: Dictionary[String, Variant] = { }
var current_level_path: String
var checkpoint_level_path: String
var total_games_played: int
var play_time: int
var total_time: int


## Returns saved [LevelState] for level scene path/uid, null for level never reached/w/o game state.
## Only reads, see get_or_create_level_state.
static func get_level_state(level_path: String) -> LevelState:
	if not has_game_state():
		return null
	return get_or_create_state().level_states.get(_get_level_state_key(level_path), null)


## Like get_level_state, but level seen for first time gets state created + saved.
## That is what counts it in get_levels_reached. Null w/o game state.
## Returned state is live: field changed on it is written by next save.
static func get_or_create_level_state(level_path: String) -> LevelState:
	var level_state_key: String = _get_level_state_key(level_path)
	if not has_game_state() or level_state_key.is_empty():
		return null
	var game_state: GameState = get_or_create_state()
	if level_state_key in game_state.level_states:
		return game_state.level_states[level_state_key]
	var new_level_state: LevelState = LevelState.new()
	game_state.level_states[level_state_key] = new_level_state
	save()
	return new_level_state


## False until save file exists, as w/ scene run straight from editor before
## game was ever started from main menu. Getters > return defaults + ∅ is saved.
static func has_game_state() -> bool:
	return _current != null or FileAccess.file_exists(save_path)


## Every access goes through here. First call loads save file/creates it.
static func get_or_create_state() -> GameState:
	if _current:
		return _current
	_current = from_dictionary(_read_save_file() if FileAccess.file_exists(save_path) else { })
	# also writes back migrated save
	save()
	return _current


## Drops state held in memory ∴ next access reads save_path again, as on game start.
## Changes since last save are lost. For tests, game never needs it.
static func unload() -> void:
	_current = null


## Writes whole state to save_path. Does ∅ before get_or_create_state.
static func save() -> void:
	if not _current:
		return
	# written beside save > moved over it ∴ crash mid write keeps old save
	var temporary_path: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if not file:
		Log.error("cannot open %s: %s" % [temporary_path, error_string(FileAccess.get_open_error())])
		return
	# sort_keys off: facts + inventory keep insertion order (journal read order, newest item)
	if not file.store_string(JSON.stringify(_current.to_dictionary(), "\t", false)):
		Log.error("cannot write %s: %s" % [temporary_path, error_string(file.get_error())])
		return
	file.close()
	var error: Error = DirAccess.rename_absolute(temporary_path, save_path)
	if error != OK:
		Log.error("cannot replace %s: %s" % [save_path, error_string(error)])


## Copies save file to path, for backup/bug report.
static func export_save(path: String) -> Error:
	save()
	return DirAccess.copy_absolute(save_path, path)


## Replaces save w/ file at path, which may be older version. Old save is kept as .backup.
## Returns false, warns + changes ∅ when file ≠ save.
## Nodes still hold old values ∴ caller must reload scene.
static func import_save(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is not Dictionary:
		Log.warn("%s is not JSON object, import stopped" % path)
		return false
	var data: Dictionary = parsed
	if not data.has("save_version"):
		Log.warn("%s has no save_version, import stopped" % path)
		return false
	if FileAccess.file_exists(save_path) and DirAccess.copy_absolute(save_path, save_path + ".backup") != OK:
		Log.error("could not back up %s, import stopped" % save_path)
		return false
	_migrate_save_to_current_version(data)
	_current = from_dictionary(data)
	save()
	return true


## Level being played, ∅ w/o game state.
static func get_current_level_path() -> String:
	if not has_game_state():
		return ""
	var game_state: GameState = get_or_create_state()
	return game_state.current_level_path


## Scene path of level node was placed in. Topmost owner, not direct one:
## inside instanced prefab direct owner is prefab root, which would share level flags
## across every level. Node added from code (no owner) gets current level.
static func get_placed_level_path(node: Node) -> String:
	if not node.owner:
		return get_current_level_path()
	return _get_placed_level(node).scene_file_path


## Pushes error when persistent_id is no [method SaveKeys.is_valid_id] or other node w/ same script
## in same level has same one. Same id = same saved flag ∴ taking one pickup would remove other after reload too.
## "" = not saved, ∅ checked.
static func check_persistent_id(node: Node, persistent_id: String) -> void:
	if persistent_id == "":
		return
	if not SaveKeys.is_valid_id(persistent_id):
		Log.error("%s: persistent_id \"%s\" must be lowercase a-z, 0-9 + _, it is part of save key" % [node.name, persistent_id])
	# added from code ∴ no level to compare against
	if not node.owner:
		return
	for other: Node in _get_placed_level(node).find_children("*", "", true, false):
		# only later one of pair reports ∴ each duplicate is one error
		if other != node and other.get_script() == node.get_script() and other.get(&"persistent_id") == persistent_id and node.is_greater_than(other):
			Log.error("%s + %s share persistent_id \"%s\", must be unique within level" % [other.name, node.name, persistent_id])
			return


# topmost owner, see get_placed_level_path. node must have owner
static func _get_placed_level(node: Node) -> Node:
	var level: Node = node.owner
	while level.owner:
		level = level.owner
	return level


## Level that continue_game goes back to, ∅ w/o game state.
static func get_checkpoint_level_path() -> String:
	if not has_game_state():
		return ""
	var game_state: GameState = get_or_create_state()
	return game_state.checkpoint_level_path


## Number of levels that have saved [LevelState].
static func get_levels_reached() -> int:
	if not has_game_state():
		return 0
	var game_state: GameState = get_or_create_state()
	return game_state.level_states.size()


## Saves immediately. Also creates [LevelState] of that level when new.
static func set_checkpoint_level_path(level_path: String) -> void:
	var game_state: GameState = get_or_create_state()
	game_state.checkpoint_level_path = level_path
	get_or_create_level_state(level_path)
	save()


## Saves immediately.
static func set_current_level_path(level_path: String) -> void:
	var game_state: GameState = get_or_create_state()
	game_state.current_level_path = level_path
	save()


## Counts one more game in total_games_played. Progress is kept, see reset.
static func start_game() -> void:
	var game_state: GameState = get_or_create_state()
	game_state.total_games_played += 1
	save()


## Makes checkpoint level current one + saves.
static func continue_game() -> void:
	var game_state: GameState = get_or_create_state()
	game_state.current_level_path = game_state.checkpoint_level_path
	save()


## Saved sanity, default when never saved/w/o game state.
static func get_saved_sanity(default: float) -> float:
	if not has_game_state():
		return default
	var game_state: GameState = get_or_create_state()
	return game_state.sanity if game_state.has_sanity else default


## Copies value into save w/o writing file, ∅ w/o game state.
## Sanity changes every physics frame ∴ file gets it on next save.
static func mirror_sanity(value: float) -> void:
	if not has_game_state():
		return
	var game_state: GameState = get_or_create_state()
	game_state.sanity = value
	game_state.has_sanity = true


## Wipes level progress, facts, inventory, sanity + play time.
## total_games_played is kept.
static func reset() -> void:
	var game_state: GameState = get_or_create_state()
	game_state.level_states.clear()
	game_state.facts.clear()
	game_state.inventory.clear()
	game_state.has_sanity = false
	game_state.sanity = 0.0
	game_state.current_level_path = ""
	game_state.checkpoint_level_path = ""
	game_state.play_time = 0
	game_state.total_time = 0
	save()


## True if flag was set in that level. Unknown level/flag = false.
## Used for "this pickup is already taken" persistence, see [member InteractableThing.persistent_id].
static func get_level_flag(level_path: String, flag: String) -> bool:
	var level_state: LevelState = get_level_state(level_path)
	return level_state != null and level_state.flags.get(flag, false)


## get_level_flag of level node was placed in, see get_placed_level_path.
## For things w/ [code]persistent_id[/code]: same key in 2 levels = 2 flags.
static func get_placed_level_flag(node: Node, flag: String) -> bool:
	return get_level_flag(get_placed_level_path(node), flag)


## set_level_flag in level node was placed in, see get_placed_level_flag.
static func set_placed_level_flag(node: Node, flag: String, value: bool = true) -> void:
	set_level_flag(get_placed_level_path(node), flag, value)


## Saves immediately. Warns + saves ∅ if level has no state.
static func set_level_flag(level_path: String, flag: String, value: bool = true) -> void:
	var level_state: LevelState = get_or_create_level_state(level_path)
	if not level_state:
		Log.warn("no level state for '%s', flag '%s' not saved" % [level_path, flag])
		return
	level_state.flags[flag] = value
	save()


## Returns fact, default when unset/w/o game state.
## Facts are global, for state that crosses levels: choices, opinions, quest stages.
## Per-level state (taken pickups) stays in get_level_flag.
## Keys use prefix /writer: [code]"choice."[/code], [code]"opinion."[/code], [code]"quest."[/code].
static func get_fact(key: String, default: Variant = false) -> Variant:
	if not has_game_state():
		return default
	return get_or_create_state().facts.get(key, default)


## Copy of every fact, empty w/o game state. Changing it changes ∅, see set_fact.
static func get_all_facts() -> Dictionary[String, Variant]:
	if not has_game_state():
		return { }
	return get_or_create_state().facts.duplicate()


## Saves immediately + emits [signal GameStateEvents.fact_changed]. Warns + saves ∅ w/o game state.
## value must be bool, int, float/String: Array/Dictionary from get_fact
## would be live + could change w/o save.
## ⚠ Renaming key breaks saves that already hold it.
static func set_fact(key: String, value: Variant = true) -> void:
	if typeof(value) not in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
		Log.error("fact '%s' must be bool, int, float or String, got %s" % [key, type_string(typeof(value))])
		return
	if not has_game_state():
		Log.warn("no game state, fact '%s' not saved" % key)
		return
	get_or_create_state().facts[key] = value
	save()
	events.fact_changed.emit(key, value)


# uid survives renaming/moving level scene, path doesnt
# scene w/o uid keeps its path as key
static func _get_level_state_key(level_path: String) -> String:
	if level_path.is_empty() or level_path.begins_with("uid://"):
		return level_path
	return ResourceUID.path_to_uid(level_path)


static func _get_save_path() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--save="):
			return "user://save_%s.json" % argument.trim_prefix("--save=")
	return "user://save.json"


# ∅ for file that ≠ JSON object, kept as .broken since next save would overwrite it
static func _read_save_file() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if parsed is not Dictionary:
		var broken_path: String = save_path + ".broken"
		Log.error("%s is not valid save, starting fresh. Old file kept as %s" % [save_path, broken_path])
		if DirAccess.rename_absolute(save_path, broken_path) != OK:
			Log.error("could not keep %s" % broken_path)
		return { }
	var data: Dictionary = parsed
	_migrate_save_to_current_version(data)
	return data


# one step /version, in order, each lifts save by one
# steps change plain file data before it becomes GameState ∴ they dont depend on current class
# never edit old step: saves already out there were written by it
static func _migrate_save_to_current_version(data: Dictionary) -> void:
	var version: int = data.get("save_version", SAVE_VERSION)
	if version > SAVE_VERSION:
		Log.error(
			"save is version %d, this game only knows %d. Loaded as is, expect missing progress."
			% [version, SAVE_VERSION],
		)
	if version < 2:
		_migrate_save_to_v2(data)
	if version < 3:
		_migrate_save_to_v3(data)
	if version < 4:
		_migrate_save_to_v4(data)
	if version < 5:
		_migrate_save_to_v5(data)
	if version < 6:
		_migrate_save_to_v6(data)


# v1 wrote -1.0 for never saved sanity, v2 leaves key out
static func _migrate_save_to_v2(data: Dictionary) -> void:
	var saved_sanity: float = data.get("sanity", 0.0)
	if saved_sanity < 0.0:
		data.erase("sanity")


# v2 used bare item + quest ids, v3 namespaces content by mod: base game = "base:"
static func _migrate_save_to_v3(data: Dictionary) -> void:
	var inventory: Dictionary = data.get("inventory", { })
	var namespaced_inventory: Dictionary = { }
	for id: String in inventory:
		namespaced_inventory[id if ":" in id else "base:" + id] = inventory[id]
	data["inventory"] = namespaced_inventory
	var facts: Dictionary = data.get("facts", { })
	var namespaced_facts: Dictionary = { }
	for key: String in facts:
		var is_bare_quest: bool = key.begins_with("quest.") and not ":" in key
		namespaced_facts["quest.base:" + key.trim_prefix("quest.") if is_bare_quest else key] = facts[key]
	data["facts"] = namespaced_facts


# v3 journal keys had no mod, v4 = journal.<mod>:<group>.<id>
static func _migrate_save_to_v4(data: Dictionary) -> void:
	var journal_facts: Dictionary = data.get("facts", { })
	var namespaced_journal: Dictionary = { }
	for key: String in journal_facts:
		var is_bare_journal: bool = key.begins_with("journal.") and not ":" in key
		namespaced_journal["journal.base:" + key.trim_prefix("journal.") if is_bare_journal else key] = journal_facts[key]
	data["facts"] = namespaced_journal


# v4 counted limited trades + one-off rewards in own facts, v5 = uses.<key> counts
static func _migrate_save_to_v5(data: Dictionary) -> void:
	var counter_facts: Dictionary = data.get("facts", { })
	var use_facts: Dictionary = { }
	for key: String in counter_facts:
		if key.begins_with("trades."):
			use_facts["uses.%s.trades" % key.trim_prefix("trades.")] = counter_facts[key]
		elif key == "teto.exams_passed":
			use_facts["uses.teto.exam_passed"] = counter_facts[key]
		elif key == "teto.told_april":
			use_facts["uses.teto.told_april"] = 1 if counter_facts[key] else 0
		elif key == "choice.wren_question":
			use_facts["uses.wren.question"] = 1
		else:
			use_facts[key] = counter_facts[key]
	data["facts"] = use_facts


# v5 journal keys = journal.<mod>:<group>.<id>, v6 = journal.<mod>:<id>, group moved into entry frontmatter
static func _migrate_save_to_v6(data: Dictionary) -> void:
	var grouped_facts: Dictionary = data.get("facts", { })
	var flat_facts: Dictionary = { }
	for key: String in grouped_facts:
		if not key.begins_with("journal."):
			flat_facts[key] = grouped_facts[key]
			continue
		var full_id: String = key.trim_prefix("journal.")
		var group_and_id: String = full_id.get_slice(":", 1)
		var id: String = group_and_id.get_slice(".", group_and_id.get_slice_count(".") - 1)
		flat_facts["journal.%s:%s" % [full_id.get_slice(":", 0), id]] = grouped_facts[key]
	data["facts"] = flat_facts


# JSON has one number type ∴ 3 reads back as 3.0, counts + quest stages must stay int
static func _convert_whole_number_to_int(value: Variant) -> Variant:
	if value is float:
		var number: float = value
		if number == floorf(number):
			return int(number)
	return value


## Plain data for save file, read back by from_dictionary.
func to_dictionary() -> Dictionary:
	var saved_levels: Dictionary[String, Dictionary] = { }
	for key: String in level_states:
		saved_levels[key] = level_states[key].to_dictionary()
	var data: Dictionary = {
		"save_version": SAVE_VERSION,
		"current_level_path": current_level_path,
		"checkpoint_level_path": checkpoint_level_path,
		"total_games_played": total_games_played,
		"play_time": play_time,
		"total_time": total_time,
		"inventory": inventory,
		"facts": facts,
		"level_states": saved_levels,
	}
	if has_sanity:
		data["sanity"] = sanity
	return data


## [code]Log.pr(this)[/code] prints to_dictionary instead of object id.
func to_pretty() -> Dictionary:
	return to_dictionary()


## Reads what to_dictionary wrote, after _migrate_save_to_current_version.
## Missing key keeps default ∴ new field needs no migration step.
static func from_dictionary(data: Dictionary) -> GameState:
	var game_state: GameState = GameState.new()
	game_state.current_level_path = data.get("current_level_path", "")
	game_state.checkpoint_level_path = data.get("checkpoint_level_path", "")
	game_state.total_games_played = data.get("total_games_played", 0)
	game_state.play_time = data.get("play_time", 0)
	game_state.total_time = data.get("total_time", 0)
	game_state.has_sanity = data.has("sanity")
	game_state.sanity = data.get("sanity", 0.0)
	var saved_inventory: Dictionary = data.get("inventory", { })
	for id: String in saved_inventory:
		var count: int = saved_inventory[id]
		game_state.inventory[id] = count
	var saved_facts: Dictionary = data.get("facts", { })
	for key: String in saved_facts:
		game_state.facts[key] = _convert_whole_number_to_int(saved_facts[key])
	var saved_levels: Dictionary = data.get("level_states", { })
	for key: String in saved_levels:
		var saved_level: Dictionary = saved_levels[key]
		game_state.level_states[key] = LevelState.from_dictionary(saved_level)
	return game_state
