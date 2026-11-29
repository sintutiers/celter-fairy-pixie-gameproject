# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sanity 0 answers (FDD Sanity): [member rule] decides what sanity 0 does, stones change it
## while playing through [method pick_rule]. Level needs [code]loses_on_sanity_zero[/code] off.
## [constant FAIL_FORWARD] = wake in last sanctuary entered, newest item gone, world counts
## it in [constant TIMES_FACT]. [constant RELOAD] = level restarts w/ [member reload_sanity].
## [constant ENDING] = sanity 0 is ending, dialogue > end credits.
## [constant BELOW_ZERO] = game goes on past 0 (FDD: sanity goes in minus? reverse options):
## [member reverse_stone] options read same but do opposite until sanity is above 0 again.
## @experimental: Prototype for FDD questions, see showcase 20_SanityZero.
class_name SanityZeroRule
extends Node

## Fact w/ how often player woke up again through [constant FAIL_FORWARD].
const TIMES_FACT: String = "sanity_zero.times"
const FAIL_FORWARD: String = "fail_forward"
const RELOAD: String = "reload"
const ENDING: String = "ending"
const BELOW_ZERO: String = "below_zero"
const REVERSE_CUE: String = "reverse_stone"
const REVERSE_BELOW_ZERO_CUE: String = "reverse_stone_below_zero"

## What sanity 0 does until a stone picks another rule.
@export_enum("ending", "fail_forward", "reload", "below_zero") var rule: String = ENDING
## Where fail forward wakes player, last entered wins, first when ∅ entered yet. Origin on floor.
@export var sanctuaries: Array[SanityArea]
## Sanity after waking up in sanctuary.
@export var wake_sanity: float = 30.0
## Sanity level restarts w/.
@export var reload_sanity: float = 25.0
## Shows current rule.
@export var rule_label: Label3D
## Has cues [code]sanity_zero_woke[/code] + [code]sanity_zero_ending[/code].
@export var dialogue: DialogueResource
## Gets [constant REVERSE_BELOW_ZERO_CUE] below 0, [constant REVERSE_CUE] otherwise.
@export var reverse_stone: InteractableThing

# static ∴ stone pick survives reload rule restarting level, ∅ = use rule export
static var _picked_rule: String = ""

var _player: Node3D
var _api: PlayerApi
var _wake_sanctuary: SanityArea


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _player or not _api.sanity or not _api.inventory or sanctuaries.is_empty() or not reverse_stone or not rule_label or not dialogue:
		Log.error("%s: needs 3D player w/ sanity + inventory, >= 1 sanctuary, reverse_stone, rule_label + dialogue" % name)
		return
	if not owner or not owner.has_method(&"change_level_to"):
		Log.error("%s: owner must be level (change_level_to) for reload rule" % name)
		return
	if _picked_rule != "":
		rule = _picked_rule
	_api.sanity.depleted.connect(_on_sanity_depleted)
	_api.sanity.changed.connect(_on_sanity_changed)
	_wake_sanctuary = sanctuaries[0]
	for sanctuary: SanityArea in sanctuaries:
		sanctuary.body_entered.connect(_on_sanctuary_entered.bind(sanctuary))
	_update_rule_label()


## Sets what sanity 0 does, [param picked] = 1 of rule constants. Stones call it w/ bind.
func pick_rule(picked: String) -> void:
	rule = picked
	_picked_rule = picked
	_update_rule_label()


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
			reverse_stone.dialogue_cue = REVERSE_BELOW_ZERO_CUE
		ENDING:
			DialogueManager.show_dialogue_balloon(dialogue, "sanity_zero_ending", [_api])
			await DialogueManager.dialogue_ended
			SceneLoader.load_scene(MaaacksGameTemplate.get_ending_scene_path())
		_:
			Log.error("%s: unknown rule \"%s\"" % [name, rule])


# any gain lifts player back above 0
func _on_sanity_changed(value: float, _ratio: float) -> void:
	if value > 0.0:
		reverse_stone.dialogue_cue = REVERSE_CUE


func _wake_in_last_sanctuary() -> void:
	_api.set_fact(TIMES_FACT, _api.get_fact(TIMES_FACT, 0) + 1)
	# insertion order ∴ last key = newest pickup
	if not _api.inventory.items.is_empty():
		var newest: ItemData = _api.inventory.items.keys().back()
		_api.remove_item(newest.get_item_id(), _api.inventory.items[newest])
	_player.global_position = _wake_sanctuary.global_position + Vector3.UP
	_api.add_sanity(wake_sanity)
	DialogueManager.show_dialogue_balloon(dialogue, "sanity_zero_woke", [_api])
