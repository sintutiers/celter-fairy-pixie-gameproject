# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Area player walks into + out of. Checks on ready it has shape + player layer 2 in mask, else
## player never enters. Hands only player bodies (body w/ [PlayerApi] [code]api[/code]) to
## [method _on_player_entered] + [method _on_player_exited], other bodies are ignored.
## Subclass overrides those 2 + calls [code]super()[/code] first in its [method Node._ready].
## Tool script only ∵ tool subclass ([ExplanationZone]) needs tool base (Godot docs "Running code in the editor"),
## subclass w/o @tool stays game only.
@tool
class_name PlayerZone
extends Area3D

## Physics layer 2 ("player"), must be in [member CollisionObject3D.collision_mask].
const PLAYER_LAYER: int = 1 << 1


func _ready() -> void:
	# w/o shape/player layer player never enters + zone does ∅
	if not get_children().any(func(child: Node) -> bool: return child is CollisionShape3D or child is CollisionPolygon3D):
		Log.error("%s: no CollisionShape3D child, player never enters" % name)
	if collision_mask & PLAYER_LAYER == 0:
		Log.error("%s: collision_mask misses player layer 2, player never enters" % name)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Player [param body] walked in, [param api] is its [PlayerApi]. Does ∅ here.
func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
	pass


## Player [param body] walked out, [param api] is its [PlayerApi]. Does ∅ here.
func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	pass


# through api like PlayerApi.find_local_player_api ∴ body can be any player body
func _on_body_entered(body: Node3D) -> void:
	var api: PlayerApi = body.get(&"api") as PlayerApi
	if api:
		_on_player_entered(body, api)


func _on_body_exited(body: Node3D) -> void:
	var api: PlayerApi = body.get(&"api") as PlayerApi
	if api:
		_on_player_exited(body, api)
