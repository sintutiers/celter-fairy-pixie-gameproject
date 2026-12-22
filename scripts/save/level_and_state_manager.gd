# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [LevelManager] that saves level paths in [GameState] + takes level list from CAMPAIGN_ID ∴ mods add/replace levels.
class_name LevelAndStateManager
extends LevelManager

const CAMPAIGN_ID: String = "base:campaign"


func _ready() -> void:
	var campaign: CampaignProfile = Profile.load_by_id(CAMPAIGN_ID) as CampaignProfile
	if campaign and scene_lister:
		var level_paths: Array[String] = []
		for level_id: String in campaign.levels:
			level_paths.append(ModLoader.get_content_path(ModLoader.LEVEL_KIND, level_id))
		scene_lister.files = level_paths
		var start_id: String = campaign.start_level if campaign.start_level != "" else campaign.levels.front()
		starting_level_path = ModLoader.get_content_path(ModLoader.LEVEL_KIND, start_id)
	super._ready()


func load_level(level_path: String) -> void:
	super.load_level(ModLoader.get_level_path(level_path))


func set_current_level_path(value: String) -> void:
	super.set_current_level_path(value)
	GameState.set_current_level_path(value)


func set_checkpoint_level_path(value: String) -> void:
	super.set_checkpoint_level_path(value)
	GameState.set_checkpoint_level_path(value)


## Saved one wins over one in manager.
func get_checkpoint_level_path() -> String:
	var state_level_path: String = GameState.get_checkpoint_level_path()
	if not state_level_path.is_empty():
		return state_level_path
	return super.get_checkpoint_level_path()
