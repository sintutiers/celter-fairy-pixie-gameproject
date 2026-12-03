# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Player inventory, [ItemData] to count. Stack of [member ItemData.max_stack]
## takes one slot, max_slots limits slots used in total.
## Saved in [member GameState.inventory] on every change + loaded on ready,
## ∴ it survives level changes + restarts. W/o game state ∅ is saved.
## Dependencies (api, optional sanity_component) are injected by body.
class_name InventoryComponent
extends Component

## Emitted after items changed for any reason, also after saved inventory loaded.
signal changed
signal item_added(item: ItemData, count: int)
## Emitted when add_inventory_item found no room.
signal add_failed(item: ItemData)
## Emitted after item was used. consumed = one was removed by that use.
signal item_used(item: ItemData, consumed: bool)

const DEFAULT_PROFILE_ID: String = "base:inventory"
## Numbers, shared by everything w/ same profile. ∅ = DEFAULT_PROFILE_ID.
@export var profile: InventoryProfile:
	get:
		if not profile:
			profile = Profile.load_by_id(DEFAULT_PROFILE_ID)
		return profile

var sanity_component: SanityComponent
## Passed to item use dialogues as extra game state.
var api: PlayerApi
## Item to count. Read only, change it through add_inventory_item + remove_inventory_item.
## Order = last added last, kept in save.
var items: Dictionary[ItemData, int] = { }

# item use dialogues are skipped while another dialogue is open
var _is_in_dialogue: bool = false
# saved items of mod not loaded now (turned off/removed), written back unchanged ∴ turning mod on again returns them
var _unloaded_mod_items: Dictionary[String, int] = { }


func has_inventory_item(item: ItemData, count: int = 1) -> bool:
	return item != null and items.get(item, 0) >= count


func get_used_slot_count() -> int:
	var used: int = 0
	for item: ItemData in items:
		used += _get_slots_needed(item, items[item])
	return used


func can_carry_item(item: ItemData, count: int = 1) -> bool:
	var have: int = items.get(item, 0)
	var extra: int = _get_slots_needed(item, have + count) - _get_slots_needed(item, have)
	return get_used_slot_count() + extra <= profile.max_slots


## All/∅. Returns false when there is no room + ∅ was added.
## Pushes error when item is null/count is below 1.
func add_inventory_item(item: ItemData, count: int = 1) -> bool:
	if not item:
		Log.error("%s: add_inventory_item got null item" % name)
		return false
	if count < 1:
		Log.error("%s: add count must be at least 1, got %d" % [name, count])
		return false
	if not can_carry_item(item, count):
		GameLog.write(&"inventory", "no room for %s" % item.get_item_id())
		add_failed.emit(item)
		return false
	var carried: int = items.get(item, 0)
	# erase first ∴ key moves to end: order = last added last, also for restacked item
	items.erase(item)
	items[item] = carried + count
	_save_inventory()
	changed.emit()
	GameLog.write(&"inventory", "+%d %s" % [count, item.get_item_id()])
	item_added.emit(item, count)
	return true


## Returns false when fewer than count are carried + ∅ was removed.
## Pushes error when item is null/count is below 1.
func remove_inventory_item(item: ItemData, count: int = 1) -> bool:
	if not item:
		Log.error("%s: remove_inventory_item got null item" % name)
		return false
	if count < 1:
		Log.error("%s: remove count must be at least 1, got %d" % [name, count])
		return false
	if not has_inventory_item(item, count):
		return false
	items[item] -= count
	if items[item] <= 0:
		items.erase(item)
	_save_inventory()
	changed.emit()
	GameLog.write(&"inventory", "-%d %s" % [count, item.get_item_id()])
	return true


## Applies item effects + consumes it if [member ItemData.consumed_on_use].
## Its use dialogue only shows when no dialogue is open.
## Returns false if item not carried, pushes error when it is null.
func use_inventory_item(item: ItemData) -> bool:
	if not item:
		Log.error("%s: use_inventory_item got null item" % name)
		return false
	if not has_inventory_item(item):
		return false
	GameLog.write(&"inventory", "used %s" % item.get_item_id())
	if sanity_component and item.sanity_restore != 0.0:
		GameLog.write(&"sanity", "add", item.sanity_restore, "from", item.get_item_id())
		sanity_component.add_sanity(item.sanity_restore)
	if item.consumed_on_use:
		remove_inventory_item(item)
	item_used.emit(item, item.consumed_on_use)
	if item.use_dialogue and not _is_in_dialogue:
		DialogueManager.show_dialogue_balloon(item.use_dialogue, item.use_dialogue_cue, [api])
	return true


func _on_ready() -> void:
	DialogueManager.dialogue_started.connect(
		func(_resource: DialogueResource) -> void:
			_is_in_dialogue = true,
	)
	DialogueManager.dialogue_ended.connect(
		func(_resource: DialogueResource) -> void:
			_is_in_dialogue = false,
	)
	_load_saved_inventory()


func _on_setup() -> void:
	_require_dependencies({ "api": api })


# only changed: ∅ was picked up, pickup toast must stay quiet
# item of core mod that is gone = error + dropped on next save, of players mod = kept aside + warning
func _load_saved_inventory() -> void:
	if not GameState.has_game_state():
		return
	var saved: Dictionary[String, int] = GameState.get_or_create_state().inventory
	for id: String in saved:
		var mod_id: String = ModLoader.get_full_content_id(id).get_slice(":", 0)
		if ModLoader.get_content_path(ItemData.CONTENT_KIND, id) == "" and not ModLoader.is_core_mod(mod_id):
			Log.warn("save holds %s x%d of mod %s that is not loaded, kept for when it is" % [id, saved[id], mod_id])
			_unloaded_mod_items[id] = saved[id]
			continue
		var item: ItemData = ItemData.load_item_by_id(id)
		if item:
			items[item] = saved[id]
	changed.emit()


# saved by id, not resource: renaming item file breaks saves that hold it
func _save_inventory() -> void:
	if not GameState.has_game_state():
		return
	var saved: Dictionary[String, int] = { }
	saved.assign(_unloaded_mod_items)
	for item: ItemData in items:
		saved[item.get_item_id()] = items[item]
	GameState.get_or_create_state().inventory = saved
	GameState.save()


func _get_slots_needed(item: ItemData, count: int) -> int:
	return ceili(float(count) / item.max_stack)
