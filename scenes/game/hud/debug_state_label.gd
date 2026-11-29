# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows sanity numbers, inventory slots + every fact as text. Developer view, see [member Hud.shows_debug_state].
## Rewritten on [signal GameStateEvents.fact_changed], [signal SanityComponent.changed] +
## [signal InventoryComponent.changed], only while shown.
class_name DebugStateLabel
extends Label

var _api: PlayerApi


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_refresh_debug_state()


# player made its api in _enter_tree, which runs before any _ready, see PlayerSpawner
func _ready() -> void:
	GameState.events.fact_changed.connect(_refresh_debug_state.unbind(2))
	_api = PlayerApi.find_local_player_api(get_tree())
	if _api:
		if _api.sanity:
			_api.sanity.changed.connect(_refresh_debug_state.unbind(2))
		if _api.inventory:
			_api.inventory.changed.connect(_refresh_debug_state)
	_refresh_debug_state()


func _refresh_debug_state() -> void:
	if not is_visible_in_tree():
		return
	var api: PlayerApi = _api
	if not api:
		text = "no player"
		return
	var lines: PackedStringArray = PackedStringArray()
	if api.sanity:
		lines.append("Sanity %.0f / %.0f (zone %d)" % [api.sanity.value, api.sanity.max_sanity, api.sanity.zone])
	if api.inventory:
		lines.append("Inventory %d / %d slots" % [api.inventory.get_used_slot_count(), api.inventory.max_slots])
		for item: ItemData in api.inventory.items:
			lines.append("  %s x%d" % [item.get_display_label(), api.inventory.items[item]])
	if not GameState.has_game_state():
		lines.append("No save data: flags, facts and pickups reset. Start from the main menu to keep them.")
	else:
		var facts: Dictionary[String, Variant] = GameState.get_all_facts()
		for key: String in facts:
			lines.append("  %s = %s" % [key, facts[key]])
			if key.begins_with(PlayerApi.QUEST_FACT_PREFIX):
				lines.append("    " + _format_quest_stage_line(key.trim_prefix(PlayerApi.QUEST_FACT_PREFIX), facts[key] as int))
	text = "\n".join(lines)


# title + journal text of quest stage, placeholder for quest journal
func _format_quest_stage_line(id: String, stage: int) -> String:
	var quest: QuestData = QuestData.load_quest_by_id(id)
	if not quest:
		return "unknown quest"
	return "%s: %s" % [quest.title, quest.stages[stage] if stage < quest.stages.size() else "done"]
