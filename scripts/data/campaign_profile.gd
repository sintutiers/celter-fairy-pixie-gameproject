# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Level order of game, see [LevelAndStateManager]. Mod adds levels by patching base:campaign,
## total conversion replaces it.
class_name CampaignProfile
extends Profile

## Level ids in play order.
@export var levels: Array[String] = []
## Level id, ∅ = first of levels.
@export var start_level: String = ""


func check_values() -> bool:
	var is_valid: bool = true
	for level_id: String in levels + ([start_level] if start_level != "" else []):
		if ModLoader.get_content_path(ModLoader.LEVEL_KIND, level_id) == "":
			Log.error("%s: no loaded mod has level %s" % [resource_path, level_id])
			is_valid = false
	return is_valid
