# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Owns every component on player [CharacterBody3D]. wire_player_components is only place that wires them
## ∴ new component = add node to scene + wire it there.
## Components are found by type among descendants ∴ one of each. Missing one is
## reported by whoever depends on it in [method Component._on_setup].
class_name PlayerBody
extends CharacterBody3D

@export var movement_profile: MovementProfile

## Set when body enters tree.
var api: PlayerApi


## Wires components under body (3D/2D) + joins it to [constant PlayerApi.GROUP].
static func wire_player_components(body: Node, profile: MovementProfile) -> PlayerApi:
	# 1 tree walk, not 1 /type
	var descendants: Array[Node] = body.find_children("*", "", true, false)
	var input: InputComponent = Component.find_node_of_type(descendants, InputComponent, body)
	var movement: PlatformerMovementBase = Component.find_node_of_type(descendants, PlatformerMovementBase, body)
	var interaction: InteractionComponent = Component.find_node_of_type(descendants, InteractionComponent, body)
	var animation: AnimationComponent = Component.find_node_of_type(descendants, AnimationComponent, body)
	var sanity: SanityComponent = Component.find_node_of_type(descendants, SanityComponent, body)
	var sanity_visuals: SanityVisualsComponent = Component.find_node_of_type(descendants, SanityVisualsComponent, body)
	var threat_feedback: ThreatFeedbackComponent = Component.find_node_of_type(descendants, ThreatFeedbackComponent, body)
	var inventory: InventoryComponent = Component.find_node_of_type(descendants, InventoryComponent, body)
	var lost_parts: LostPartsComponent = Component.find_node_of_type(descendants, LostPartsComponent, body)
	var net_sync: NetSyncComponent = Component.find_node_of_type(descendants, NetSyncComponent, body)
	# AnimatedSprite3D + 2D share no base class
	var sprite: Node = Component.find_node_of_type(descendants, AnimatedSprite3D if body is Node3D else AnimatedSprite2D, body)
	var api: PlayerApi = PlayerApi.new(inventory, sanity)
	api.body = body
	# 3D only: camera + spots are 3D
	if body is CharacterBody3D:
		api.stage = Stage.new(body as CharacterBody3D)
	body.add_to_group(PlayerApi.GROUP)

	if sanity and interaction:
		interaction.interact_started.connect(sanity.pause_sanity_drain)
		interaction.interact_ended.connect(sanity.resume_sanity_drain)
	if sanity_visuals:
		sanity_visuals.sanity_component = sanity
	# 3D only: on 2D body its body stays null ∴ it reports that
	if threat_feedback:
		threat_feedback.sanity_component = sanity
		threat_feedback.sanity_visuals = sanity_visuals
		threat_feedback.body = body as Node3D
	if inventory:
		inventory.sanity_component = sanity
		inventory.api = api
	if movement:
		movement.profile = profile
		movement.input_component = input
		movement.interaction_component = interaction
		movement.state_chart = Component.find_node_of_type(descendants, StateChart, body)
	# body + shape are typed /dimension
	if movement is Movement3DComponent:
		(movement as Movement3DComponent).body = body as CharacterBody3D
		(movement as Movement3DComponent).collision_shape = Component.find_node_of_type(descendants, CollisionShape3D, body)
	elif movement is Movement2DComponent:
		(movement as Movement2DComponent).body = body as CharacterBody2D
		(movement as Movement2DComponent).collision_shape = Component.find_node_of_type(descendants, CollisionShape2D, body)
	# 3D only, same as threat feedback
	if interaction:
		interaction.body = body as Node3D
		interaction.api = api
		interaction.input_component = input
	if animation:
		animation.sprite = sprite
		animation.movement_component = movement
	if lost_parts:
		lost_parts.sprite = sprite
		lost_parts.movement_component = movement
		lost_parts.inventory = inventory
	if net_sync:
		net_sync.body = body
		net_sync.sprite = sprite
	return api


func _enter_tree() -> void:
	# runs again when body is moved in tree
	if api:
		return
	api = wire_player_components(self, movement_profile)
