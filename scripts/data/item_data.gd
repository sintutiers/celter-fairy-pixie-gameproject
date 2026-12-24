# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## One kind of item, .tres in items/ of mod. Id = [code]<mod id>:<file name>[/code], bare file name = base game.
class_name ItemData
extends Profile

const CONTENT_KIND: StringName = &"item"

@export var display_name: String = ""
## Shown in [PocketsPage].
@export_multiline var description: String = ""
## 1 = no stacking.
@export_range(1, 99, 1) var max_stack: int = 1
@export var consumed_on_use: bool = true
## Negative drains.
@export var sanity_restore: float = 0.0
## Needed to go on ∴ [SanityZeroRule] never takes it.
@export var is_quest_item: bool = false
## Running w/o hand spills it, see [LostPartsComponent].
@export var spills_one_handed: bool = false
@export_group("Use")
## Only when item is used outside dialogue.
@export var use_dialogue: DialogueResource
@export var use_dialogue_cue: String = "start"


## Null + error when it does not exist.
static func load_item_by_id(id: String) -> ItemData:
	var path: String = ModLoader.get_content_path(CONTENT_KIND, id)
	if path == "":
		Log.error("no item '%s' in any loaded mod" % id)
		return null
	return load(path) as ItemData


## Using it does something, rest is only for dialogue/carrying.
func is_usable() -> bool:
	return use_dialogue != null or sanity_restore != 0.0


## Id when display_name is ∅.
func get_display_label() -> String:
	return display_name if display_name != "" else get_item_id()


## Full id ([code]base:bread[/code]).
func get_item_id() -> String:
	return ModLoader.get_content_id(resource_path)
