# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Quest answer (FDD quests: structure + tracking, journal UI?): board lists every started quest
## w/ title + current stage text, done ones say so. Read from quest facts, see [method PlayerApi.get_quest_stage].
## Rewrites itself on every quest fact change ([signal GameStateEvents.fact_changed]).
## W/o game state ∅ is saved ∴ board stays empty.
## @experimental: Prototype for FDD questions, see showcase 22_Endings.
class_name QuestLog
extends Label3D


func _ready() -> void:
	GameState.events.fact_changed.connect(_on_fact_changed)
	refresh_quest_log()


## Rewrites board from saved quest facts.
func refresh_quest_log() -> void:
	var lines: PackedStringArray = PackedStringArray(["QUESTS"])
	var facts: Dictionary[String, Variant] = GameState.get_all_facts()
	for key: String in facts:
		if not key.begins_with(PlayerApi.QUEST_FACT_PREFIX):
			continue
		var quest: QuestData = QuestData.load_quest_by_id(key.trim_prefix(PlayerApi.QUEST_FACT_PREFIX))
		if not quest:
			continue
		var stage: int = facts[key]
		lines.append("%s: %s" % [quest.title, "done" if stage >= quest.stages.size() else quest.stages[stage]])
	if lines.size() == 1:
		lines.append("nothing yet")
	text = "\n".join(lines)


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key.begins_with(PlayerApi.QUEST_FACT_PREFIX):
		refresh_quest_log()
