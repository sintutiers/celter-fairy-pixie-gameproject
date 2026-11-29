# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Ledger answer (GDD Debt Ledger: unpaid debt gets called in at bad time): while player owes
## [member creditor] ([method PlayerApi.get_debt_to]) + sanity drops to/below [member call_zone],
## parent [InteractableThing] appears next to player + talks like interact press
## ([method InteractionComponent.execute_interaction]). Its dialogue decides what calling in costs.
## Player busy/in dialogue = skipped, next drop tries again.
## @experimental: Prototype for FDD questions, see questions rooms.
class_name DebtCollector
extends Node

## Debt key, same as in dialogue [code]add_debt_to("<creditor>", 1)[/code].
@export var creditor: String = ""
## Highest sanity zone it comes in.
@export var call_zone: int = 1
## Appears this far from player, toward camera ∴ in view, in metres.
@export var distance: float = 1.8

var _thing: InteractableThing
var _player: Node3D
var _api: PlayerApi
var _interaction: InteractionComponent


func _ready() -> void:
	_thing = get_parent() as InteractableThing
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if _player:
		_interaction = Component.find_descendant_of_type(_player, InteractionComponent) as InteractionComponent
	if not _thing or not _interaction or not _api.sanity or creditor == "":
		Log.error("%s: needs InteractableThing parent, creditor + 3D player w/ interaction + sanity" % name)
		return
	_api.sanity.zone_changed.connect(_on_sanity_zone_changed)


func _on_sanity_zone_changed(zone: int) -> void:
	if zone > call_zone or _api.get_debt_to(creditor) <= 0:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var toward_camera: Vector3 = camera.global_position - _player.global_position if camera else Vector3.BACK
	toward_camera.y = 0.0
	var spot: Vector3 = _player.global_position + toward_camera.normalized() * distance
	_thing.global_position = Vector3(spot.x, _thing.global_position.y, spot.z)
	_interaction.execute_interaction(_thing)
