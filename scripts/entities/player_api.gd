# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Narrow interface to local player, same for 2D + 3D.
## Dialogue files + [InteractableThing] only call its methods ∴ inventory + sanity
## can change w/o touching them. Other code (HUD, [code]DebugCommands[/code], [SanityArea])
## reads inventory + sanity directly.
## Made by [PlayerBody] + [PlayerBody2D], passed to dialogues as extra game state:
## [codeblock]
## if has_item("showcase_key")
##     $> add_item("aspect_of_hate", 2)
##     $> add_opinion("cassie", 1)
##     $> add_favor_from("fairy", 2)
##     $> advance_quest("help_cassie")
## [/codeblock]
## Items are ids, see [method ItemData.load_item_by_id].
class_name PlayerApi
extends RefCounted

## Group player body joins, see find_local_player_api.
const GROUP: StringName = &"player"
## Repeatable trades /npc before they stop dealing, see can_trade_with.
## Bread loaf + hate pile never run out ∴ w/o cap borrow/pay back loops forever.
const TRADE_LIMITS: Dictionary[String, int] = {
	"teto": 3,
	"cassie": 3,
	"fairy": 3,
	"hedge": 3,
	"wren": 3,
}

## [PlayerBody]/[PlayerBody2D] this belongs to, set by [method PlayerBody.wire_player_components].
## For world things that need player position. Null in tests that make api by hand.
var body: Node
## Null when player has ∅. Item methods > push error.
var inventory: InventoryComponent
## Null when player has ∅. add_sanity > pushes error.
var sanity: SanityComponent


func _init(inventory_: InventoryComponent, sanity_: SanityComponent) -> void:
	inventory = inventory_
	sanity = sanity_


## Local player interface/null when no player is in tree.
static func find_local_player_api(tree: SceneTree) -> PlayerApi:
	var player: Node = tree.get_first_node_in_group(GROUP)
	return player.get(&"api") if player else null


## Returns false if there is no room.
func add_item(id: String, count: int = 1) -> bool:
	return _require_inventory() and inventory.add_inventory_item(ItemData.load_item_by_id(id), count)


## Returns false if fewer are carried.
func remove_item(id: String, count: int = 1) -> bool:
	return _require_inventory() and inventory.remove_inventory_item(ItemData.load_item_by_id(id), count)


func has_item(id: String, count: int = 1) -> bool:
	return _require_inventory() and inventory.has_inventory_item(ItemData.load_item_by_id(id), count)


## Uses item, see [method InventoryComponent.use_inventory_item].
func use_item(id: String) -> bool:
	return _require_inventory() and inventory.use_inventory_item(ItemData.load_item_by_id(id))


## Hit: loses amount sanity + plays hit effects, see [method SanityComponent.take_sanity_damage].
func take_sanity_damage(amount: float) -> void:
	if not sanity:
		Log.error("player has no SanityComponent, take_sanity_damage(%s) ignored" % amount)
		return
	GameLog.write(&"sanity", "hit", amount, "from", "%.1f" % sanity.value)
	sanity.take_sanity_damage(amount)


## Adds amount to sanity, negative drains. See [method SanityComponent.add_sanity].
func add_sanity(amount: float) -> void:
	if not sanity:
		Log.error("player has no SanityComponent, add_sanity(%s) ignored" % amount)
		return
	GameLog.write(&"sanity", "add", amount, "to", "%.1f" % sanity.value)
	sanity.add_sanity(amount)


## Sanity value. Dialogue: [code]if get_sanity() <= 0[/code].
func get_sanity() -> float:
	if not sanity:
		Log.error("player has no SanityComponent, get_sanity() returns 0")
		return 0.0
	return sanity.value


## Sanity stage as FDD counts it: 0 = full (75-100), 3 = lowest (0-25) w/ default thresholds.
## Reverse of [member SanityComponent.zone] (0 = lowest) ∴ dialogue reads like FDD.
func get_sanity_stage() -> int:
	if not sanity:
		Log.error("player has no SanityComponent, get_sanity_stage() returns 0")
		return 0
	return sanity.thresholds.size() - sanity.zone


## Returns flag in current level, false when unset.
## For state that crosses levels use get_fact.
## ⚠ Needs game state, see [GameState]. Scene run directly from
## editor has ∅ ∴ this always returns false.
func get_level_flag(flag: String) -> bool:
	return GameState.get_level_flag(GameState.get_current_level_path(), flag)


## Sets flag in current level + saves, see [method GameState.set_level_flag].
## W/o game state it warns + saves ∅.
func set_level_flag(flag: String, value: bool = true) -> void:
	GameLog.write(&"ledger", "level flag", flag, "=", value)
	GameState.set_level_flag(GameState.get_current_level_path(), flag, value)


## Returns global fact/default when unset. See [method GameState.get_fact].
func get_fact(key: String, default: Variant = false) -> Variant:
	return GameState.get_fact(key, default)


## Sets global fact + saves, see [method GameState.set_fact].
## Every dialogue choice should end up here, in add_opinion, add_favor_from,
## add_debt_to/in advance_quest: no fake choices.
func set_fact(key: String, value: Variant = true) -> void:
	GameLog.write(&"ledger", key, "=", value)
	GameState.set_fact(key, value)


## Marks journal entry link ([code]group/id[/code], [code]mod:group/id[/code]) written, once ∴ toast shows once.
## Group [constant Journal.PAGES_GROUP] = real journal, others = memories. Missing entry file = error + ∅.
func add_journal_entry(link: String) -> void:
	var fact_key: String = Journal.get_journal_fact_key_from_link(link)
	if not FileAccess.file_exists(Journal.get_journal_file_path(fact_key)):
		Log.error("journal entry '%s' has no file %s" % [link, Journal.get_journal_file_path(fact_key)])
		return
	if get_fact(fact_key, null) == null:
		set_fact(fact_key)


## Hidden value answer (GDD cut list "fun value", FDD hidden meter): 1 to 100, rolled on first call
## + saved ∴ same whole save. Dialogue checks ranges for rare lines, player never sees number.
## W/o game state ∅ is saved ∴ 0.
## @experimental: Prototype for FDD questions, see showcase 19_Npc.
func get_fun_value() -> int:
	if get_fact(SaveKeys.FUN_VALUE_FACT, null) == null:
		set_fact(SaveKeys.FUN_VALUE_FACT, randi_range(1, 100))
	return get_fact(SaveKeys.FUN_VALUE_FACT, 0)


## How much npc likes player, 0 when they never met. Hidden from player.
func get_opinion(npc: String) -> int:
	return get_fact(SaveKeys.OPINION_FACT_PREFIX + npc, 0)


func add_opinion(npc: String, amount: int) -> void:
	set_fact(SaveKeys.OPINION_FACT_PREFIX + npc, get_opinion(npc) + amount)


## Size of what npc owes player, 0 when ∅. Other direction is get_debt_to,
## both can be open w/ same npc at once.
func get_favor_from(npc: String) -> int:
	return get_fact(SaveKeys.FAVOR_FACT_PREFIX + npc, 0)


## Adds amount to get_favor_from, negative spends.
## Returns false + spends ∅ when less is owed.
func add_favor_from(npc: String, amount: int) -> bool:
	return _add_to_ledger_fact(SaveKeys.FAVOR_FACT_PREFIX + npc, amount)


## Size of what player owes npc, 0 when ∅. Other direction is get_favor_from.
func get_debt_to(npc: String) -> int:
	return get_fact(SaveKeys.DEBT_FACT_PREFIX + npc, 0)


## Every open favor + debt, 1 line /npc sorted by name ("Fairy: owes you 1, you owe 2."),
## "" when ∅ open. For npcs that read ledger out ([code]{{get_ledger_text()}}[/code]).
func get_ledger_text() -> String:
	var npcs: PackedStringArray = PackedStringArray()
	for key: String in GameState.get_all_facts():
		for prefix: String in [SaveKeys.FAVOR_FACT_PREFIX, SaveKeys.DEBT_FACT_PREFIX]:
			if key.begins_with(prefix) and not key.trim_prefix(prefix) in npcs:
				npcs.append(key.trim_prefix(prefix))
	npcs.sort()
	var lines: PackedStringArray = PackedStringArray()
	for npc: String in npcs:
		var parts: PackedStringArray = PackedStringArray()
		if get_favor_from(npc) > 0:
			parts.append("owes you %d" % get_favor_from(npc))
		if get_debt_to(npc) > 0:
			parts.append("you owe %d" % get_debt_to(npc))
		if not parts.is_empty():
			lines.append("%s: %s." % [npc.capitalize(), ", ".join(parts)])
	return "\n".join(lines)


## Adds amount to get_debt_to, negative pays off.
## Returns false + pays ∅ when less is owed.
func add_debt_to(npc: String, amount: int) -> bool:
	return _add_to_ledger_fact(SaveKeys.DEBT_FACT_PREFIX + npc, amount)


## True while npc still does repeatable trades (borrow, pay back, give bread...):
## uses of its trades key < TRADE_LIMITS, see can_use. Pushes error + false for npc ∅ in it.
func can_trade_with(npc: String) -> bool:
	if not TRADE_LIMITS.has(npc):
		Log.error("'%s' has no trade limit, add it to PlayerApi.TRADE_LIMITS" % npc)
		return false
	return can_use(SaveKeys.TRADES_USE_KEY % npc, TRADE_LIMITS[npc])


func add_trade_with(npc: String) -> void:
	add_use(SaveKeys.TRADES_USE_KEY % npc)


## True while key (fact shape, e.g. teto.said_name) was used < limit times, saved ∴ whole save.
## For rewards inside repeatable talk/things (retake exam, talk again, reusable well).
## Checking never counts ∴ fits option conditions, count w/ add_use:
## [codeblock]
## - Drink [if can_use("world.well_clean") /]
##     $> add_use("world.well_clean")
## [/codeblock]
func can_use(key: String, limit: int = 1) -> bool:
	return get_fact(SaveKeys.USES_FACT_PREFIX + key, 0) < limit


func add_use(key: String) -> void:
	set_fact(SaveKeys.USES_FACT_PREFIX + key, get_fact(SaveKeys.USES_FACT_PREFIX + key, 0) + 1)


## can_use + add_use in 1: true + counts while under limit. For if blocks in picked branch:
## [codeblock]
## if try_use("teto.said_name")
##     $> add_sanity(10)
## [/codeblock]
func try_use(key: String, limit: int = 1) -> bool:
	if not can_use(key, limit):
		return false
	add_use(key)
	return true


## Stage of quest w/ id: -1 = not started, see [method QuestData.get_saved_stage].
func get_quest_stage(id: String) -> int:
	return QuestData.get_saved_stage(id)


func is_quest_started(id: String) -> bool:
	return get_quest_stage(id) >= 0


func is_quest_done(id: String) -> bool:
	var quest: QuestData = QuestData.load_quest_by_id(id)
	var stage: int = get_fact(QuestData.get_stage_fact_key(id), -1)
	return quest != null and quest.is_done(stage)


## Starts quest/moves it to its next stage. Pushes error when already done.
func advance_quest(id: String) -> void:
	var quest: QuestData = QuestData.load_quest_by_id(id)
	if not quest:
		return
	var stage: int = get_quest_stage(id)
	if quest.is_done(stage):
		Log.error("quest '%s' is already done, advance_quest ignored" % id)
		return
	set_fact(QuestData.get_stage_fact_key(id), stage + 1)


# favors + debts never go below 0: owing other way is its own fact
func _add_to_ledger_fact(key: String, amount: int) -> bool:
	var size: int = get_fact(key, 0) + amount
	if size < 0:
		Log.error("'%s' is %d, cannot add %d" % [key, size - amount, amount])
		return false
	set_fact(key, size)
	return true


func _require_inventory() -> bool:
	if not inventory:
		Log.error("player has no InventoryComponent")
	return inventory != null
