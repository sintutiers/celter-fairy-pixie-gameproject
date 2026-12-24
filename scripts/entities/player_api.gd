# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Interface to local player, same for 2D + 3D. Dialogue files + [InteractableThing] only use this
## ∴ inventory + sanity can change w/o touching them. Dialogues get it as extra game state:
## [codeblock]
## if has_item("showcase_key")
##     $> add_item("aspect_of_hate", 2)
##     $> add_opinion("cassie", 1)
##     $> advance_quest("help_cassie")
## [/codeblock]
class_name PlayerApi
extends RefCounted

const GROUP: StringName = &"player"
## Trades /npc before they stop dealing ∵ bread loaf + hate pile never run out ∴ borrow/pay back would loop forever.
const TRADE_LIMITS: Dictionary[String, int] = {
	"teto": 3,
	"cassie": 3,
	"fairy": 3,
	"hedge": 3,
	"wren": 3,
}

## [PlayerBody]/[PlayerBody2D] this belongs to. Null in tests that make api by hand.
var body: Node
## Null when player has ∅, item methods > push error.
var inventory: InventoryComponent
## Null when player has ∅, sanity methods > push error.
var sanity: SanityComponent
## Cutscene directions, [code]$> stage.fade_out(0.5)[/code]. Null for 2D player.
var stage: Stage


func _init(inventory_: InventoryComponent, sanity_: SanityComponent) -> void:
	inventory = inventory_
	sanity = sanity_


## Null when no player is in tree.
static func find_local_player_api(tree: SceneTree) -> PlayerApi:
	var player: Node = tree.get_first_node_in_group(GROUP)
	return player.get(&"api") if player else null


## False when there is no room.
func add_item(id: String, count: int = 1) -> bool:
	return _require_inventory() and inventory.add_inventory_item(ItemData.load_item_by_id(id), count)


## False when fewer are carried.
func remove_item(id: String, count: int = 1) -> bool:
	return _require_inventory() and inventory.remove_inventory_item(ItemData.load_item_by_id(id), count)


func has_item(id: String, count: int = 1) -> bool:
	return _require_inventory() and inventory.has_inventory_item(ItemData.load_item_by_id(id), count)


## See [method InventoryComponent.use_inventory_item].
func use_item(id: String) -> bool:
	return _require_inventory() and inventory.use_inventory_item(ItemData.load_item_by_id(id))


## Plays hit effects.
func take_sanity_damage(amount: float) -> void:
	if not sanity:
		Log.error("player has no SanityComponent, take_sanity_damage(%s) ignored" % amount)
		return
	GameLog.write(&"sanity", "hit", amount, "from", "%.1f" % sanity.value)
	sanity.take_sanity_damage(amount)


## Negative = [method take_sanity_damage].
func add_sanity(amount: float) -> void:
	if amount < 0.0:
		take_sanity_damage(-amount)
		return
	if not sanity:
		Log.error("player has no SanityComponent, add_sanity(%s) ignored" % amount)
		return
	GameLog.write(&"sanity", "add", amount, "to", "%.1f" % sanity.value)
	sanity.add_sanity(amount)


func get_sanity() -> float:
	if not sanity:
		Log.error("player has no SanityComponent, get_sanity() returns 0")
		return 0.0
	return sanity.value


## Like FDD counts it: 0 = full, 3 = lowest. ⚠ Reverse of [member SanityComponent.zone].
func get_sanity_stage() -> int:
	if not sanity:
		Log.error("player has no SanityComponent, get_sanity_stage() returns 0")
		return 0
	return sanity.thresholds.size() - sanity.zone


## Of current level, use get_fact for state that crosses levels.
## ⚠ Always false w/o game state (scene run directly from editor).
func get_level_flag(flag: String) -> bool:
	return GameState.get_level_flag(GameState.get_current_level_path(), flag)


## Of current level. Warns + saves ∅ w/o game state.
func set_level_flag(flag: String, value: bool = true) -> void:
	GameLog.write(&"ledger", "level flag", flag, "=", value)
	GameState.set_level_flag(GameState.get_current_level_path(), flag, value)


## See [method GameState.get_fact].
func get_fact(key: String, default: Variant = false) -> Variant:
	return GameState.get_fact(key, default)


## See [method GameState.set_fact]. Every dialogue choice should end up here/in add_opinion, add_favor_from,
## add_debt_to/advance_quest: no fake choices.
func set_fact(key: String, value: Variant = true) -> void:
	GameLog.write(&"ledger", key, "=", value)
	GameState.set_fact(key, value)


## Opens [PlayerBook] on [MirrorPage] once dialogue ended. ∅ happens when level runs alone (F6).
func look_in_mirror() -> void:
	GameState.events.mirror_requested.emit()


## Link = [code]id[/code]/[code]mod:id[/code]. Only once ∴ toast shows once. Missing entry file = error + ∅.
func add_journal_entry(link: String) -> void:
	var fact_key: String = Journal.get_journal_fact_key_from_link(link)
	if Journal.get_journal_file_path(fact_key) == "":
		Log.error("journal entry '%s' has no file" % link)
		return
	if get_fact(fact_key, null) == null:
		set_fact(fact_key)


## 1 to 100, rolled on first call + saved ∴ same whole save. For rare lines, player never sees it
## (GDD cut list "fun value", FDD hidden meter). 0 w/o game state.
## @experimental: Prototype for FDD questions, see showcase 19_Npc.
func get_fun_value() -> int:
	if get_fact(SaveKeys.FUN_VALUE_FACT, null) == null:
		set_fact(SaveKeys.FUN_VALUE_FACT, randi_range(1, 100))
	return get_fact(SaveKeys.FUN_VALUE_FACT, 0)


## 0 when they never met. Hidden from player.
func get_opinion(npc: String) -> int:
	return get_fact(SaveKeys.OPINION_FACT_PREFIX + npc, 0)


func add_opinion(npc: String, amount: int) -> void:
	set_fact(SaveKeys.OPINION_FACT_PREFIX + npc, get_opinion(npc) + amount)


## What npc owes player. get_debt_to can be open w/ same npc at once.
func get_favor_from(npc: String) -> int:
	return get_fact(SaveKeys.FAVOR_FACT_PREFIX + npc, 0)


## Negative spends, false + ∅ spent when less is owed.
func add_favor_from(npc: String, amount: int) -> bool:
	return _add_to_ledger_fact(SaveKeys.FAVOR_FACT_PREFIX + npc, amount)


## What player owes npc.
func get_debt_to(npc: String) -> int:
	return get_fact(SaveKeys.DEBT_FACT_PREFIX + npc, 0)


## What everyone together owes player.
func get_total_favors() -> int:
	return _get_ledger_total(SaveKeys.FAVOR_FACT_PREFIX)


## What player owes everyone together. 3 = bankrupt, nobody deals anymore.
func get_total_debt() -> int:
	return _get_ledger_total(SaveKeys.DEBT_FACT_PREFIX)


## 1 favor of whoever owes player, false + ∅ spent when nobody does.
func spend_any_favor() -> bool:
	for key: String in GameState.get_all_facts():
		if key.begins_with(SaveKeys.FAVOR_FACT_PREFIX) and get_fact(key) > 0:
			return _add_to_ledger_fact(key, -1)
	return false


## Every open favor + debt, 1 line /npc ("Fairy: owes you 1, you owe 2."), "" when ∅ open.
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


## Negative pays off, false + ∅ paid when less is owed.
func add_debt_to(npc: String, amount: int) -> bool:
	return _add_to_ledger_fact(SaveKeys.DEBT_FACT_PREFIX + npc, amount)


## Under its TRADE_LIMITS. Pushes error + false for npc ∅ in it.
func can_trade_with(npc: String) -> bool:
	if not TRADE_LIMITS.has(npc):
		Log.error("'%s' has no trade limit, add it to PlayerApi.TRADE_LIMITS" % npc)
		return false
	return can_use(SaveKeys.TRADES_USE_KEY % npc, TRADE_LIMITS[npc])


func add_trade_with(npc: String) -> void:
	add_use(SaveKeys.TRADES_USE_KEY % npc)


## key (e.g. teto.said_name) was used < limit times this save. For rewards inside repeatable talk/things.
## Only checks ∴ fits option conditions, count w/ add_use:
## [codeblock]
## - Drink [if can_use("world.well_clean") /]
##     $> add_use("world.well_clean")
## [/codeblock]
func can_use(key: String, limit: int = 1) -> bool:
	return get_fact(SaveKeys.USES_FACT_PREFIX + key, 0) < limit


func add_use(key: String) -> void:
	set_fact(SaveKeys.USES_FACT_PREFIX + key, get_fact(SaveKeys.USES_FACT_PREFIX + key, 0) + 1)


## can_use + add_use in 1, for if blocks in picked branch:
## [codeblock]
## if try_use("teto.said_name")
##     $> add_sanity(10)
## [/codeblock]
func try_use(key: String, limit: int = 1) -> bool:
	if not can_use(key, limit):
		return false
	add_use(key)
	return true


## -1 = not started.
func get_quest_stage(id: String) -> int:
	return QuestData.get_saved_stage(id)


func is_quest_started(id: String) -> bool:
	return get_quest_stage(id) >= 0


func is_quest_done(id: String) -> bool:
	var quest: QuestData = QuestData.load_quest_by_id(id)
	return quest != null and quest.is_done(get_quest_stage(id))


## Starts quest/moves it to next stage. Pushes error when already done.
func advance_quest(id: String) -> void:
	var quest: QuestData = QuestData.load_quest_by_id(id)
	if not quest:
		return
	var stage: int = get_quest_stage(id)
	if quest.is_done(stage):
		Log.error("quest '%s' is already done, advance_quest ignored" % id)
		return
	set_fact(QuestData.get_stage_fact_key(id), stage + 1)


func _get_ledger_total(prefix: String) -> int:
	var total: int = 0
	for key: String in GameState.get_all_facts():
		if key.begins_with(prefix):
			total += get_fact(key)
	return total


# never below 0: owing other way is its own fact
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
