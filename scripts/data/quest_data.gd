# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## One quest/favor, .tres in quests/ of a mod. Id = [code]<mod id>:<file name>[/code], bare
## file name = base game, which is what .dialogue files use: [code]advance_quest("help_cassie")[/code].
## Holds no progress, that is fact get_stage_fact_key, see [method PlayerApi.get_quest_stage].
## Rewards are given by dialogue that advances quest, it can react to full inventory.
class_name QuestData
extends Profile

const CONTENT_KIND: StringName = &"quest"

@export var title: String = ""
## Journal text /stage, index = stage. Stage equal to size = done.
## ⚠ Inserting/removing stage shifts meaning of saved stages.
@export var stages: PackedStringArray = PackedStringArray()


## Loads quest w/ this id. Pushes error + returns null if it does not exist.
static func load_quest_by_id(id: String) -> QuestData:
	var path: String = ModLoader.get_content_path(CONTENT_KIND, id)
	if path == "":
		Log.error("no quest '%s' in any loaded mod" % id)
		return null
	return load(path) as QuestData


## Fact holding stage of quest w/ id, [code]"quest.base:feed_tree"[/code]. Full id ∴ bare + full id share it.
static func get_stage_fact_key(id: String) -> String:
	return SaveKeys.QUEST_FACT_PREFIX + ModLoader.get_full_content_id(id)


## Saved stage of quest w/ id: -1 = not started/no such quest (error), see stages.
static func get_saved_stage(id: String) -> int:
	# loaded only to fail loudly on typo, bare fact lookup would return -1 forever
	if not load_quest_by_id(id):
		return -1
	return GameState.get_fact(get_stage_fact_key(id), -1)


func is_done(stage: int) -> bool:
	return stage >= stages.size()


## Journal text of stage, "done" past last stage, "not started" below 0.
func get_stage_text(stage: int) -> String:
	if stage < 0:
		return "not started"
	return "done" if is_done(stage) else stages[stage]


## "title: stage text" of stage, 1 line /quest on boards + debug views.
func get_stage_line(stage: int) -> String:
	return "%s: %s" % [title, get_stage_text(stage)]
