# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## One kind of item, .tres in items/ of a mod. Id = [code]<mod id>:<file name>[/code], bare
## file name = base game, which is what .dialogue files use: [code]add_item("apple")[/code].
## See [ModLoader].
class_name ItemData
extends Profile

const CONTENT_KIND: StringName = &"item"

## Name shown to player, see get_display_label.
@export var display_name: String = ""
## Item text for future inventory UI, not shown yet.
@export_multiline var description: String = ""
## 1 = no stacking.
@export_range(1, 99, 1) var max_stack: int = 1
## Removes one from inventory on use.
@export var consumed_on_use: bool = true
## Added to sanity on use. Negative drains.
@export var sanity_restore: float = 0.0
@export_group("Use")
## Shown when item is used outside dialogue.
@export var use_dialogue: DialogueResource
## Cue in use_dialogue that starts on use.
@export var use_dialogue_cue: String = "start"


## Loads item w/ this id. Pushes error + returns null if it does not exist.
static func load_item_by_id(id: String) -> ItemData:
	var path: String = ModLoader.get_content_path(CONTENT_KIND, id)
	if path == "":
		Log.error("no item '%s' in any loaded mod" % id)
		return null
	return load(path) as ItemData


## Name shown to player, display_name/id when that is ∅.
func get_display_label() -> String:
	return display_name if display_name != "" else get_item_id()


## Full id ([code]base:bread[/code]), what save + [method PlayerApi.add_item] use.
func get_item_id() -> String:
	return ModLoader.get_content_id(resource_path)
