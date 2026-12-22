# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base of every tuning profile: typed numbers of 1 system, shared by every instance using it.
## ⚠ Shared ∴ game code never writes fields at runtime (rule 15).
## Layers, last wins: values in .tres > [code][patch profile <id>][/code] of mods > [constant ModLoader.USER_TUNING_FILE].
class_name Profile
extends Resource

## Id of parent profile: every field still at its default takes parents value, also when that changes later.
## E.g. fast wisp: [code]based_on = "core_wisp:wisp"[/code] + only speed. ∅ = none.
## Field set to exactly its default inherits too ∵ .tres does not store it.
@export var based_on: String = ""


## Pushes error /wrong value, false when any. Runs after load, patches + tuning.
func check_values() -> bool:
	return true


## Null + error when ∅ loaded mod has it.
static func load_by_id(id: String) -> Profile:
	var path: String = ModLoader.get_content_path(ModLoader.PROFILE_KIND, id)
	if path == "":
		Log.error("no profile %s in any loaded mod" % id)
		return null
	return load(path) as Profile
