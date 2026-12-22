# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows sanity numbers, inventory slots + every fact. Developer view, hidden in hud.tscn, show it w/ Editable Children.
class_name DebugStateLabel
extends Label

var _api: PlayerApi


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_refresh_debug_state()


# player made its api in _enter_tree, see PlayerSpawner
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
	if not _api:
		text = "no player"
		return
	var lines: PackedStringArray = PackedStringArray()
	if _api.sanity:
		lines.append("Sanity %.0f / %.0f (zone %d)" % [_api.sanity.value, _api.sanity.max_sanity, _api.sanity.zone])
	if _api.inventory:
		lines.append("Inventory %d / %d slots" % [_api.inventory.get_used_slot_count(), _api.inventory.profile.max_slots])
		for item: ItemData in _api.inventory.items:
			lines.append("  %s x%d" % [item.get_display_label(), _api.inventory.items[item]])
	if not GameState.has_game_state():
		lines.append("No save data: flags, facts and pickups reset. Start from the main menu to keep them.")
	else:
		var facts: Dictionary[String, Variant] = GameState.get_all_facts()
		for key: String in facts:
			lines.append("  %s = %s" % [key, facts[key]])
			if key.begins_with(SaveKeys.QUEST_FACT_PREFIX):
				var quest: QuestData = QuestData.load_quest_by_id(key.trim_prefix(SaveKeys.QUEST_FACT_PREFIX))
				lines.append("    " + (quest.get_stage_line(facts[key] as int) if quest else "unknown quest"))
	text = "\n".join(lines)
