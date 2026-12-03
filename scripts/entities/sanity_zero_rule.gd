# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sanity 0 answers (FDD Sanity): rule decides what sanity 0 does, stones change it
## while playing through [constant SaveKeys.SANITY_ZERO_RULE_FACT] (stone finished_fact). Level needs [code]loses_on_sanity_zero[/code] off.
## FAIL_FORWARD = wake in last [SanityArea] of WAKE_GROUP entered, newest item gone, world counts
## it in [constant SaveKeys.SANITY_ZERO_TIMES_FACT]. RELOAD = level restarts w/ reload_sanity.
## ENDING = sanity 0 is ending, dialogue > end credits.
## BELOW_ZERO = game goes on past 0 (FDD: sanity goes in minus? reverse options):
## reverse_stone dialogue options read same but do opposite while sanity <= 0 (dialogue checks it).
## Finds things through group + dialogue, not node references ∴ they can be placeholders/swapped by mods.
## @experimental: Prototype for FDD questions, see showcase 20_SanityZero.
class_name SanityZeroRule
extends Node

const FAIL_FORWARD: String = "fail_forward"
const RELOAD: String = "reload"
const ENDING: String = "ending"
const BELOW_ZERO: String = "below_zero"
## Group of sanctuaries fail forward wakes player in, set on them in level. Only own level counts.
## First in tree when ∅ entered yet.
const WAKE_GROUP: StringName = &"sanity_zero_wake"

## What sanity 0 does until a stone picks another rule. Saved pick wins over it.
@export_enum("ending", "fail_forward", "reload", "below_zero") var rule: String = ENDING
## Sanity after waking up in sanctuary.
@export var wake_sanity: float = 30.0
## Sanity level restarts w/.
@export var reload_sanity: float = 25.0
@export var rule_label: Label3D
## Has cues [code]sanity_zero_woke[/code] + [code]sanity_zero_ending[/code].
@export var dialogue: DialogueResource

var _player: Node3D
var _api: PlayerApi
var _wake_sanctuary: SanityArea


func _ready() -> void:
	_api = PlayerApi.find_local_player_api(get_tree())
	_player = _api.body as Node3D if _api else null
	var sanctuaries: Array[SanityArea] = []
	sanctuaries.assign(get_tree().get_nodes_in_group(WAKE_GROUP).filter(
		func(node: Node) -> bool: return node is SanityArea and (not owner or owner.is_ancestor_of(node))
	))
	if not _player or not _api.sanity or not _api.inventory or sanctuaries.is_empty() or not rule_label or not dialogue:
		Log.error("%s: needs 3D player w/ sanity + inventory, >= 1 SanityArea in group %s, rule_label + dialogue" % [name, WAKE_GROUP])
		return
	if not owner or not owner.has_method(&"change_level_to"):
		Log.error("%s: owner must be level (change_level_to) for reload rule" % name)
		return
	# fact ∴ pick survives reload rule restarting level
	rule = GameState.get_fact(SaveKeys.SANITY_ZERO_RULE_FACT, rule)
	GameState.events.fact_changed.connect(_on_fact_changed)
	_api.sanity.depleted.connect(_on_sanity_depleted)
	_wake_sanctuary = sanctuaries[0]
	for sanctuary: SanityArea in sanctuaries:
		sanctuary.body_entered.connect(_on_sanctuary_entered.bind(sanctuary))
	_update_rule_label()


## Sets what sanity 0 does, picked = 1 of rule constants.
func pick_rule(picked: String) -> void:
	rule = picked
	_update_rule_label()


func _on_fact_changed(key: String, value: Variant) -> void:
	if key == SaveKeys.SANITY_ZERO_RULE_FACT:
		pick_rule(str(value))


func _update_rule_label() -> void:
	rule_label.text = "AT SANITY 0: %s" % rule.replace("_", " ").to_upper()


func _on_sanctuary_entered(body: Node3D, sanctuary: SanityArea) -> void:
	if body == _player:
		_wake_sanctuary = sanctuary


func _on_sanity_depleted() -> void:
	match rule:
		FAIL_FORWARD:
			_wake_in_last_sanctuary()
		RELOAD:
			# saved on level exit ∴ restarted level loads it
			_api.add_sanity(reload_sanity - _api.sanity.value)
			owner.change_level_to(owner.scene_file_path)
		BELOW_ZERO:
			# game goes on, reverse_stone dialogue flips itself
			pass
		ENDING:
			DialogueManager.show_dialogue_balloon(dialogue, "sanity_zero_ending", [_api])
			await DialogueManager.dialogue_ended
			SceneLoader.load_scene(MaaacksGameTemplate.get_ending_scene_path())
		_:
			Log.error("%s: unknown rule \"%s\"" % [name, rule])


func _wake_in_last_sanctuary() -> void:
	_api.set_fact(SaveKeys.SANITY_ZERO_TIMES_FACT, _api.get_fact(SaveKeys.SANITY_ZERO_TIMES_FACT, 0) + 1)
	# insertion order ∴ last key = newest pickup
	if not _api.inventory.items.is_empty():
		var newest: ItemData = _api.inventory.items.keys().back()
		_api.remove_item(newest.get_item_id(), _api.inventory.items[newest])
	_player.global_position = _wake_sanctuary.global_position + Vector3.UP
	_api.add_sanity(wake_sanity)
	DialogueManager.show_dialogue_balloon(dialogue, "sanity_zero_woke", [_api])
