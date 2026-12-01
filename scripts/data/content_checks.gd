# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Checks content that only fails once player reaches it: every .dialogue file for unknown item + quest ids,
## unclosed option conditions, fact keys w/o prefix + unknown tags (check_dialogue_files),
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


## Id of every item .tres in [constant ItemData.DIR], also console autocomplete for give + use.
static func get_all_item_ids() -> Array[String]:
	var ids: Array[String] = []
	# not DirAccess: in export it lists PCK contents, not original file names
	for file: String in ResourceLoader.list_directory(ItemData.DIR):
		if file.get_extension() == "tres":
			ids.append(file.get_basename())
	return ids


## Every file w/ extension below directory, EXCLUDED_DIRECTORIES skipped.
## Source files only, in export use [method ResourceLoader.list_directory] like get_all_item_ids.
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
## that is not [code]<who>.<what>[/code] + tag not in [constant DialogueBalloon.TAGS] in .dialogue files.
## Literal ids + keys only.
## Returns problem count, 0 = all fine.
static func check_dialogue_files() -> int:
	# typo in .dialogue id only fails once line is reached ∴ rare branches slip through testing
	var id_call_pattern: RegEx = RegEx.create_from_string(
		"\\b(add_item|remove_item|has_item|use_item|get_quest_stage|is_quest_started|is_quest_done|advance_quest)\\(\\s*\"([^\"]*)\"",
	)
	# option condition must end in " /]", plain "]" compiles but shows as text + is never checked
	var unclosed_condition_pattern: RegEx = RegEx.create_from_string("(?m)^\\s*- .*\\[if [^\\]]*[^/]\\]$")
	# facts have no list ∴ only shape is checked: key starts w/ who wrote it
	var fact_call_pattern: RegEx = RegEx.create_from_string("\\b(get_fact|set_fact)\\(\\s*\"([^\"]*)\"")
	var fact_key_pattern: RegEx = RegEx.create_from_string("^[a-z0-9_]+\\.[a-z0-9_.]+$")
	# unknown tag shows line w/o effect, nothing else notices
	var tags_pattern: RegEx = RegEx.create_from_string("\\[#([^\\]]*)\\]")
	var problem_count: int = 0
	for path: String in find_files("res://", "dialogue"):
		var text: String = FileAccess.get_file_as_string(path)
		for found: RegExMatch in unclosed_condition_pattern.search_all(text):
			Log.error("%s:%d: option condition must end in \" /]\"" % [path, _get_line_number(text, found)])
			problem_count += 1
		for found: RegExMatch in id_call_pattern.search_all(text):
			var id: String = found.get_string(2)
			var directory: String = QuestData.DIR if "quest" in found.get_string(1) else ItemData.DIR
			if ResourceLoader.exists("%s%s.tres" % [directory, id]):
				continue
			Log.error(
				"%s:%d: %s(\"%s\") but %s%s.tres does not exist"
				% [path, _get_line_number(text, found), found.get_string(1), id, directory, id],
			)
			problem_count += 1
		for found: RegExMatch in fact_call_pattern.search_all(text):
			if fact_key_pattern.search(found.get_string(2)):
				continue
			Log.error(
				"%s:%d: fact \"%s\" must be <who>.<what>, lowercase, e.g. choice.helped_teto"
				% [path, _get_line_number(text, found), found.get_string(2)],
			)
			problem_count += 1
		for found: RegExMatch in tags_pattern.search_all(text):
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
			Log.error("%s%s.tres is not ItemData" % [ItemData.DIR, id])
			problem_count += 1
		elif item.use_dialogue and item.use_dialogue_cue not in item.use_dialogue.get_cues():
			Log.error(
				"%s: use_dialogue_cue \"%s\" not in %s"
				% [item.resource_path, item.use_dialogue_cue, item.use_dialogue.resource_path],
			)
			problem_count += 1
	for file: String in ResourceLoader.list_directory(QuestData.DIR):
		if file.get_extension() != "tres":
			continue
		var quest: QuestData = QuestData.load_quest_by_id(file.get_basename())
		if not quest:
			Log.error("%s%s is not QuestData" % [QuestData.DIR, file])
			problem_count += 1
		elif quest.title == "" or quest.stages.is_empty():
			# ∅ stages = first advance_quest finishes it
			Log.error("%s needs title + at least 1 stage" % quest.resource_path)
			problem_count += 1
	return problem_count
#endregion


#region Journal check
## Pushes error for every journal .md below directory w/o [code]# title[/code] first line
## + every entry link [code][title](group/id)[/code] w/o file + brace that is no
## [code]{true|memory}[/code] marker. Returns problem count, 0 = all fine.
static func check_journal_files(directory: String = Journal.JOURNAL_DIR) -> int:
	var problem_count: int = 0
	# url, mail + header anchor links MarkdownLabel opens itself
	var entry_link: RegEx = RegEx.create_from_string("\\]\\(([^():#\\s]+)\\)")
	var memory_marker: RegEx = RegEx.create_from_string(Journal.MEMORY_MARKER_PATTERN)
	for path: String in find_files(directory, "md"):
		var journal_text: String = FileAccess.get_file_as_string(path)
		if not journal_text.begins_with("# "):
			Log.error("%s must start w/ \"# title\"" % path)
			problem_count += 1
		# brace left after valid markers = typo, would show raw in game
		var without_markers: String = memory_marker.sub(journal_text, "", true)
		if "{" in without_markers or "}" in without_markers:
			Log.error("%s: brace that is no {true|memory} marker" % path)
			problem_count += 1
		for found: RegExMatch in entry_link.search_all(journal_text):
			var target: String = Journal.get_journal_file_path(
				Journal.get_journal_fact_key_from_link(found.get_string(1)),
			)
			if not FileAccess.file_exists(target):
				Log.error("%s:%d: link to %s, no such entry" % [path, _get_line_number(journal_text, found), target])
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
