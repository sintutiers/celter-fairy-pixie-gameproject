# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base of every tuning profile ([MovementProfile], [SanityProfile], [WispProfile] ...): typed numbers
## of 1 system, shared by every instance using it ∴ 1 patch/console tweak/tuning file line changes all.
## Each system defines own subclass, this only holds what every profile needs.
## In a mods profiles/ folder = [ModLoader] content kind profile, id [code]<mod id>:<file name>[/code].
## Layers, last wins: values in .tres > [code][patch profile <id>][/code] of mods > user tuning file
## ([constant ModLoader.USER_TUNING_FILE]). ⚠ Shared ∴ game code never writes fields at runtime (rule 15).
class_name Profile
extends Resource

## Profile id this starts from: every field still at its default takes parents value.
## For variants like a fast wisp: [code]based_on = "core_wisp:wisp"[/code] + only speed changed. ∅ = none.
## Default = not saved in .tres ∴ a field set to exactly default value also inherits.
## Live: parent change (patch, console, tuning) reaches inherited fields, own patch of a field ends it.
@export var based_on: String = ""


## Pushes error /wrong value, false when any. Override in subclass, runs after load, patches + tuning.
func check_values() -> bool:
	return true


## Profile w/ id from loaded mods, null + error when ∅ has it. Default for component profile exports.
static func load_by_id(id: String) -> Profile:
	var path: String = ModLoader.get_content_path(ModLoader.PROFILE_KIND, id)
	if path == "":
		Log.error("no profile %s in any loaded mod" % id)
		return null
	return load(path) as Profile
