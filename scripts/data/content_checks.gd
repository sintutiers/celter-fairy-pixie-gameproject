# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Checks content that only fails once player reaches it: every .dialogue file for unknown item + quest ids,
## unclosed option conditions, fact keys w/o prefix, missing journal entries + unknown tags (check_dialogue_files),
## every item + quest .tres (check_content_files), every journal .md (check_journal_files),
## files still used from archive folders (check_archive_use).
## [code]DebugCommands[/code] runs them on start from editor, test_content.gd runs them ∴ CI fails on them too.
class_name ContentChecks
extends RefCounted

## Never searched by find_files, same skips as .githooks/pre-commit: not our code/not valid GDScript.
const EXCLUDED_DIRECTORIES: Array[String] = [
	"res://addons",
	"res://godot_state_charts_examples",
	"res://spacetime_bindings",
	"res://scripts/ARCHIVE SCRIPTS",
	"res://scripts/templates",
]
## Old unused files. Exports skip sound archive ∴ anything still used from it is missing in builds.
const ARCHIVE_DIRECTORIES: Array[String] = [
	"res://The Amazing Art and Sound Folder/archive",
	"res://scripts/ARCHIVE SCRIPTS",
]
## Files that can point at other files by path/uid.
const REFERENCING_EXTENSIONS: Array[String] = ["tscn", "tres", "gd", "dialogue"]

# typo in .dialogue id only fails once line is reached ∴ rare branches slip through testing
static var _content_id_call_regex: RegEx = RegEx.create_from_string(
	"\\b(add_item|remove_item|has_item|use_item|get_quest_stage|is_quest_started|is_quest_done|advance_quest)\\(\\s*\"([^\"]*)\"",
)
# option condition must end in " /]", plain "]" compiles but shows as text + is never checked
static var _unclosed_condition_regex: RegEx = RegEx.create_from_string("(?m)^\\s*- .*\\[if [^\\]]*[^/]\\]$")
# facts have no list ∴ only shape is checked: key starts w/ who wrote it
static var _fact_call_regex: RegEx = RegEx.create_from_string("\\b(get_fact|set_fact|can_use|add_use|try_use)\\(\\s*\"([^\"]*)\"")
static var _fact_key_regex: RegEx = RegEx.create_from_string("^[a-z0-9_]+\\.[a-z0-9_.]+$")
# missing entry only errors once player gets there
static var _journal_call_regex: RegEx = RegEx.create_from_string("\\badd_journal_entry\\(\\s*\"([^\"]*)\"")
# unknown tag shows line w/o effect, nothing else notices
static var _tags_regex: RegEx = RegEx.create_from_string("\\[#([^\\]]*)\\]")


## Full id of every item in loaded mods, also console autocomplete for give + use.
static func get_all_item_ids() -> Array[String]:
	return ModLoader.get_content_ids(ItemData.CONTENT_KIND)


## Every file w/ extension below directory, EXCLUDED_DIRECTORIES skipped.
## Source files only, in export use [method ResourceLoader.list_directory] like [ModLoader].
static func find_files(directory: String, extension: String) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	if directory in EXCLUDED_DIRECTORIES:
		return paths
	# DirAccess skips hidden folders ∴ .godot + worktree copies are not read
	for folder: String in DirAccess.get_directories_at(directory):
		paths.append_array(find_files(directory.path_join(folder), extension))
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() == extension:
			paths.append(directory.path_join(file))
	return paths


#region Dialogue check
## Pushes error for every unknown item/quest id, unclosed option condition, fact key
## that is not [code]<who>.<what>[/code], journal entry w/o file + tag not in [constant DialogueBalloon.TAGS] in .dialogue files.
## Literal ids + keys only.
## Returns problem count, 0 = all fine.
static func check_dialogue_files() -> int:
	var problem_count: int = 0
	for path: String in find_files("res://", "dialogue"):
		var text: String = FileAccess.get_file_as_string(path)
		problem_count += _check_dialogue_conditions(path, text)
		problem_count += _check_dialogue_content_ids(path, text)
		problem_count += _check_dialogue_fact_keys(path, text)
		problem_count += _check_dialogue_journal_entries(path, text)
		problem_count += _check_dialogue_tags(path, text)
	return problem_count


static func _check_dialogue_conditions(path: String, text: String) -> int:
	var problem_count: int = 0
	for found: RegExMatch in _unclosed_condition_regex.search_all(text):
		Log.error("%s:%d: option condition must end in \" /]\"" % [path, _get_line_number(text, found)])
		problem_count += 1
	return problem_count


static func _check_dialogue_content_ids(path: String, text: String) -> int:
	var problem_count: int = 0
	for found: RegExMatch in _content_id_call_regex.search_all(text):
		var id: String = found.get_string(2)
		var kind: StringName = QuestData.CONTENT_KIND if "quest" in found.get_string(1) else ItemData.CONTENT_KIND
		if ModLoader.get_content_path(kind, id) != "":
			continue
		Log.error(
			"%s:%d: %s(\"%s\") but no loaded mod has %s %s"
			% [path, _get_line_number(text, found), found.get_string(1), id, kind, ModLoader.get_full_content_id(id)],
		)
		problem_count += 1
	return problem_count


static func _check_dialogue_fact_keys(path: String, text: String) -> int:
	var problem_count: int = 0
	for found: RegExMatch in _fact_call_regex.search_all(text):
		if _fact_key_regex.search(found.get_string(2)):
			continue
		Log.error(
			"%s:%d: fact \"%s\" must be <who>.<what>, lowercase, e.g. choice.helped_teto"
			% [path, _get_line_number(text, found), found.get_string(2)],
		)
		problem_count += 1
	return problem_count


static func _check_dialogue_journal_entries(path: String, text: String) -> int:
	var problem_count: int = 0
	for found: RegExMatch in _journal_call_regex.search_all(text):
		if Journal.get_journal_file_path(Journal.get_journal_fact_key_from_link(found.get_string(1))) != "":
			continue
		Log.error(
			"%s:%d: add_journal_entry(\"%s\") but no entry w/ that id"
			% [path, _get_line_number(text, found), found.get_string(1)],
		)
		problem_count += 1
	return problem_count


static func _check_dialogue_tags(path: String, text: String) -> int:
	var problem_count: int = 0
	for found: RegExMatch in _tags_regex.search_all(text):
		# [#a, #b=value] = tags a + b
		for tag: String in found.get_string(1).split(","):
			var tag_name: String = tag.strip_edges().trim_prefix("#").get_slice("=", 0)
			if tag_name in DialogueBalloon.TAGS:
				continue
			Log.error(
				"%s:%d: tag \"%s\" not in DialogueBalloon.TAGS %s"
				% [path, _get_line_number(text, found), tag_name, DialogueBalloon.TAGS],
			)
			problem_count += 1
	return problem_count


static func _get_line_number(text: String, found: RegExMatch) -> int:
	return text.count("\n", 0, found.get_start()) + 1
#endregion


#region Content check
## Pushes error for every item + quest .tres that is wrong type, item w/ missing
## [member ItemData.use_dialogue_cue] + quest w/o title/stages. Returns problem count, 0 = all fine.
static func check_content_files() -> int:
	# broken .tres only fails once dialogue/pickup reaches it ∴ all are checked
	var problem_count: int = 0
	for id: String in get_all_item_ids():
		var item: ItemData = ItemData.load_item_by_id(id)
		if not item:
			Log.error("%s at %s is not ItemData" % [id, ModLoader.get_content_path(ItemData.CONTENT_KIND, id)])
			problem_count += 1
		elif item.use_dialogue and item.use_dialogue_cue not in item.use_dialogue.get_cues():
			Log.error(
				"%s: use_dialogue_cue \"%s\" not in %s"
				% [item.resource_path, item.use_dialogue_cue, item.use_dialogue.resource_path],
			)
			problem_count += 1
	for id: String in ModLoader.get_content_ids(QuestData.CONTENT_KIND):
		var quest: QuestData = QuestData.load_quest_by_id(id)
		if not quest:
			Log.error("%s at %s is not QuestData" % [id, ModLoader.get_content_path(QuestData.CONTENT_KIND, id)])
			problem_count += 1
		elif quest.title == "" or quest.stages.is_empty():
			# ∅ stages = first advance_quest finishes it
			Log.error("%s needs title + at least 1 stage" % quest.resource_path)
			problem_count += 1
	return problem_count
#endregion


#region Journal check
## Pushes error for every journal .md below directory w/o group in frontmatter, w/o [code]# title[/code]
## after it, w/ same file name (= id) as other one + every entry link [code][title](id)[/code] w/o file
## + brace that is no [code]{true|memory}[/code] marker. Returns problem count, 0 = all fine.
## directory ∅ = journal folder of base mod.
static func check_journal_files(directory: String = "") -> int:
	if directory == "":
		directory = Journal.get_journal_directory()
	var problem_count: int = 0
	# url, mail + header anchor links MarkdownLabel opens itself
	var entry_link: RegEx = RegEx.create_from_string("\\]\\(([^():#\\s]+)\\)")
	var memory_marker: RegEx = RegEx.create_from_string(Journal.MEMORY_MARKER_PATTERN)
	# id > first file w/ it
	var paths_by_id: Dictionary[String, String] = {}
	for path: String in find_files(directory, "md"):
		var file_text: String = FileAccess.get_file_as_string(path)
		var journal_text: String = Journal.remove_frontmatter(file_text)
		var id: String = path.get_file().get_basename()
		if paths_by_id.has(id):
			Log.error("%s: id \"%s\" already used by %s, file names must be unique" % [path, id, paths_by_id[id]])
			problem_count += 1
		paths_by_id[id] = path
		if not SaveKeys.is_valid_id(Journal.get_frontmatter(file_text).get("group", "")):
			Log.error("%s needs frontmatter w/ group: lowercase a-z, 0-9 + _" % path)
			problem_count += 1
		if not journal_text.begins_with("# "):
			Log.error("%s must start w/ \"# title\" after frontmatter" % path)
			problem_count += 1
		# brace left after valid markers = typo, would show raw in game
		var without_markers: String = memory_marker.sub(journal_text, "", true)
		if "{" in without_markers or "}" in without_markers:
			Log.error("%s: brace that is no {true|memory} marker" % path)
			problem_count += 1
		# file_text ∴ line numbers count frontmatter too
		for found: RegExMatch in entry_link.search_all(file_text):
			if Journal.get_journal_file_path(Journal.get_journal_fact_key_from_link(found.get_string(1))) == "":
				Log.error("%s:%d: link to %s, no such entry" % [path, _get_line_number(file_text, found), found.get_string(1)])
				problem_count += 1
	return problem_count
#endregion


#region Archive check
## Pushes error for every scene, resource, script + .dialogue outside ARCHIVE_DIRECTORIES
## that points at file inside them, by path or uid. Returns problem count, 0 = all fine.
static func check_archive_use() -> int:
	# path/uid text > archived file
	var archived: Dictionary[String, String] = {}
	for directory: String in ARCHIVE_DIRECTORIES:
		for path: String in _find_archived_files(directory):
			archived[path] = path
			var uid: int = ResourceLoader.get_resource_uid(path)
			if uid != ResourceUID.INVALID_ID:
				archived[ResourceUID.id_to_text(uid)] = path
	var problem_count: int = 0
	for extension: String in REFERENCING_EXTENSIONS:
		for path: String in find_files("res://", extension):
			if _is_archived(path):
				continue
			var text: String = FileAccess.get_file_as_string(path)
			for reference: String in archived:
				if reference in text:
					Log.error("%s uses %s from archive, exports skip it ∴ move it out" % [path, archived[reference]])
					problem_count += 1
	return problem_count


static func _is_archived(path: String) -> bool:
	for directory: String in ARCHIVE_DIRECTORIES:
		if path.begins_with(directory + "/"):
			return true
	return false


# every file below directory w/o Godot sidecars (.import, .uid), those carry no content of own
static func _find_archived_files(directory: String) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for folder: String in DirAccess.get_directories_at(directory):
		paths.append_array(_find_archived_files(directory.path_join(folder)))
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() not in ["import", "uid"]:
			paths.append(directory.path_join(file))
	return paths
#endregion
