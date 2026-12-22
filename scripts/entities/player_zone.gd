# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Area player walks into + out of, other bodies are ignored.
## Subclass overrides _on_player_entered + _on_player_exited, calls [code]super()[/code] first in its _ready.
## Tool script only ∵ tool subclass ([ExplanationZone]) needs tool base.
@tool
class_name PlayerZone
extends Area3D

## Physics layer 2 ("player"), must be in [member CollisionObject3D.collision_mask].
const PLAYER_LAYER: int = 1 << 1


func _ready() -> void:
	# else player never enters + zone does ∅
	if not get_children().any(func(child: Node) -> bool: return child is CollisionShape3D or child is CollisionPolygon3D):
		Log.error("%s: no CollisionShape3D child, player never enters" % name)
	if collision_mask & PLAYER_LAYER == 0:
		Log.error("%s: collision_mask misses player layer 2, player never enters" % name)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
	pass


func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	pass


# through api ∴ body can be any player body
func _on_body_entered(body: Node3D) -> void:
	var api: PlayerApi = body.get(&"api") as PlayerApi
	if api:
		_on_player_entered(body, api)


func _on_body_exited(body: Node3D) -> void:
	var api: PlayerApi = body.get(&"api") as PlayerApi
	if api:
		_on_player_exited(body, api)
