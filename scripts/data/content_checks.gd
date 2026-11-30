# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Checks content that only fails once player reaches it: every .dialogue file for unknown item + quest ids,
## unclosed option conditions, fact keys w/o prefix + unknown tags ([method check_dialogue_files]),
## every item + quest .tres ([method check_content_files]), every journal .md ([method check_journal_files]).
## [code]DebugCommands[/code] runs them on start from editor, test_content.gd runs them ∴ CI fails on them too.
class_name ContentChecks
extends RefCounted


## Id of every item .tres in [constant ItemData.DIR], also console autocomplete for give + use.
static func get_all_item_ids() -> Array[String]:
	var ids: Array[String] = []
	# not DirAccess: in export it lists PCK contents, not original file names
	for file: String in ResourceLoader.list_directory(ItemData.DIR):
		if file.get_extension() == "tres":
			ids.append(file.get_basename())
	return ids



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
	for path: String in find_dialogue_files("res://"):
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


## Every .dialogue file below [param directory], addons skipped (only example dialogue there).
static func find_dialogue_files(directory: String) -> PackedStringArray:
	# DirAccess skips hidden folders ∴ .godot + worktree copies are not read
	var files: PackedStringArray = PackedStringArray()
	for folder: String in DirAccess.get_directories_at(directory):
		if folder != "addons":
			files.append_array(find_dialogue_files(directory.path_join(folder)))
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() == "dialogue":
			files.append(directory.path_join(file))
	return files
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
## Pushes error for every journal .md below [param directory] w/o [code]# title[/code] first line
## + every entry link [code][title](group/id)[/code] w/o file. Returns problem count, 0 = all fine.
static func check_journal_files(directory: String = ExplanationZone.JOURNAL_DIR) -> int:
	var problem_count: int = 0
	# url, mail + header anchor links MarkdownLabel opens itself
	var entry_link: RegEx = RegEx.create_from_string("\\]\\(([^():#\\s]+)\\)")
	for folder: String in DirAccess.get_directories_at(directory):
		problem_count += check_journal_files(directory.path_join(folder))
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() != "md":
			continue
		var path: String = directory.path_join(file)
		var journal_text: String = FileAccess.get_file_as_string(path)
		if not journal_text.begins_with("# "):
			Log.error("%s must start w/ \"# title\"" % path)
			problem_count += 1
		for found: RegExMatch in entry_link.search_all(journal_text):
			var target: String = ExplanationZone.get_journal_file_path(
				ExplanationZone.get_journal_fact_key_from_link(found.get_string(1)),
			)
			if not FileAccess.file_exists(target):
				Log.error("%s:%d: link to %s, no such entry" % [path, _get_line_number(journal_text, found), target])
				problem_count += 1
	return problem_count
#endregion
