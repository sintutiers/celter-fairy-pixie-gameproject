# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## What sanity 0 does (FDD Sanity), stones pick rule through [constant SaveKeys.SANITY_ZERO_RULE_FACT].
## ⚠ Level needs [code]loses_on_sanity_zero[/code] off.
## FAIL_FORWARD = wake in last sanctuary of WAKE_GROUP, newest item gone ([member ItemData.is_quest_item] stays).
## RELOAD = level restarts.
## Waits until open dialogue ended, ∅ happens when that gave sanity back.
## ENDING = dialogue > end credits. BELOW_ZERO = game goes on, reverse_stone dialogue options do opposite.
## @experimental: Prototype for FDD questions, see showcase 20_SanityZero.
class_name SanityZeroRule
extends Node

const FAIL_FORWARD: String = "fail_forward"
const RELOAD: String = "reload"
const ENDING: String = "ending"
const BELOW_ZERO: String = "below_zero"
## Sanctuaries player can wake in, set on them in level. First in tree when ∅ entered yet.
## Player stands on their [Marker3D] child, w/o one in middle.
const WAKE_GROUP: StringName = &"sanity_zero_wake"

## Until stone picks another one, saved pick wins.
@export_enum("ending", "fail_forward", "reload", "below_zero") var rule: String = ENDING
## After FAIL_FORWARD.
@export var wake_sanity: float = 30.0
## After RELOAD.
@export var reload_sanity: float = 25.0
## ∅ = rule is not shown.
@export var rule_label: Label3D
## Has cues [code]sanity_zero_woke[/code] + [code]sanity_zero_ending[/code].
## First one gets lost_item: name of item that is gone, "" = pockets were empty.
@export var dialogue: DialogueResource

var _player: Node3D
var _api: PlayerApi
var _interaction: InteractionComponent
var _wake_sanctuary: SanityArea
var _is_dialogue_running: bool = false


func _ready() -> void:
	_api = PlayerApi.find_local_player_api(get_tree())
	_player = _api.body as Node3D if _api else null
	_interaction = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	var sanctuaries: Array[SanityArea] = []
	sanctuaries.assign(get_tree().get_nodes_in_group(WAKE_GROUP).filter(
		func(node: Node) -> bool: return node is SanityArea and (not owner or owner.is_ancestor_of(node))
	))
	if not _player or not _api.sanity or not _api.inventory or sanctuaries.is_empty() or not dialogue:
		Log.error("%s: needs 3D player w/ sanity + inventory, >= 1 SanityArea in group %s + dialogue" % [name, WAKE_GROUP])
		return
	if not owner or not owner.has_method(&"change_level_to"):
		Log.error("%s: owner must be level (change_level_to) for reload rule" % name)
		return
	# fact ∴ pick survives RELOAD
	rule = GameState.get_fact(SaveKeys.SANITY_ZERO_RULE_FACT, rule)
	GameState.events.fact_changed.connect(_on_fact_changed)
	_api.sanity.depleted.connect(_on_sanity_depleted)
	DialogueManager.dialogue_started.connect(func(_resource: DialogueResource) -> void: _is_dialogue_running = true)
	DialogueManager.dialogue_ended.connect(func(_resource: DialogueResource) -> void: _is_dialogue_running = false)
	_wake_sanctuary = sanctuaries[0]
	for sanctuary: SanityArea in sanctuaries:
		sanctuary.body_entered.connect(_on_sanctuary_entered.bind(sanctuary))
	_update_rule_label()


## picked = 1 of rule constants.
func pick_rule(picked: String) -> void:
	rule = picked
	_update_rule_label()


func _on_fact_changed(key: String, value: Variant) -> void:
	if key == SaveKeys.SANITY_ZERO_RULE_FACT:
		pick_rule(str(value))


func _update_rule_label() -> void:
	if not rule_label:
		return
	rule_label.text = "AT SANITY 0: %s" % rule.replace("_", " ").to_upper()


func _on_sanctuary_entered(body: Node3D, sanctuary: SanityArea) -> void:
	if body == _player:
		_wake_sanctuary = sanctuary


func _on_sanity_depleted() -> void:
	# choice in dialogue took last bit ∴ else 2 balloons are open at once
	if _is_dialogue_running:
		await DialogueManager.dialogue_ended
		if _interaction and _interaction.is_locked:
			await _interaction.interact_ended
		# out of tree = that dialogue ended level
		if not is_inside_tree() or _api.get_sanity() > 0.0:
			return
	match rule:
		FAIL_FORWARD:
			_wake_in_last_sanctuary()
		RELOAD:
			# saved on level exit ∴ restarted level loads it
			_api.add_sanity(reload_sanity - _api.sanity.value)
			owner.change_level_to(owner.scene_file_path)
		BELOW_ZERO:
			# reverse_stone dialogue flips itself
			pass
		ENDING:
			DialogueManager.show_dialogue_balloon(dialogue, "sanity_zero_ending", [_api])
			await DialogueManager.dialogue_ended
			SceneLoader.load_scene(MaaacksGameTemplate.get_ending_scene_path())
		_:
			Log.error("%s: unknown rule \"%s\"" % [name, rule])


func _wake_in_last_sanctuary() -> void:
	_api.set_fact(SaveKeys.SANITY_ZERO_TIMES_FACT, _api.get_fact(SaveKeys.SANITY_ZERO_TIMES_FACT, 0) + 1)
	var lost_item: String = ""
	# last key = newest pickup
	var losable_items: Array[ItemData] = _api.inventory.items.keys().filter(func(item: ItemData) -> bool: return not item.is_quest_item)
	if not losable_items.is_empty():
		var newest: ItemData = losable_items.back()
		lost_item = newest.get_display_label().to_lower()
		_api.remove_item(newest.get_item_id(), _api.inventory.items[newest])
	# black until dialogue ended, see Stage
	_api.stage.fade_out(0.0)
	var wake_spot: Node3D = Component.find_descendant_of_type(_wake_sanctuary, Marker3D) as Node3D
	_api.stage.teleport_player_to(wake_spot if wake_spot else _wake_sanctuary)
	# before add_sanity: it changes zone ∴ DebtCollector would start talking too
	if _interaction:
		_interaction.lock_until_dialogue_ended()
	_api.add_sanity(wake_sanity)
	DialogueManager.show_dialogue_balloon(dialogue, "sanity_zero_woke", [_api, { "lost_item": lost_item }])
