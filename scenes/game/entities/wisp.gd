# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Real-time combat (FDD Combat option C), showcase 16_Combat: floats at player, touch = sanity hit,
## interact press near it = branch swing, [member hits] swings kill it.
## [member is_fake] = looks same, ∅ damage + gone on first swing/touch ∴ player cant tell
## them apart before hitting. Interaction is swing for now ∵ no attack input yet.
## Equipment = carried items, see [member weakness_item] + [member reveal_item]. Low sanity = faster.
## Weak to iron nail from fairy quest stump ∴ keeping it vs giving it to fairy is a choice.
## Joins enemy group ∴ [ThreatFeedbackComponent] plays heartbeat + vignette near it.
## @experimental: Prototype until FDD combat decision.
class_name Wisp
extends InteractableThing

## Swings until it dies.
@export var hits: int = 3
## Sanity lost per touch.
@export var touch_sanity: float = 8.0
## Metres /second it floats at player.
@export var speed: float = 2.0
## Starts chasing when player is this close, in metres.
@export var chase_range: float = 9.0
## How far a swing/touch throws it back, in metres.
@export var knockback: float = 2.5
## Fake: ∅ damage, gone on first swing/touch.
@export var is_fake: bool = false
## Sits on player layer 2, see [constant PlayerZone.PLAYER_LAYER].
@export var touch_area: Area3D
## Hidden on fake while player carries [member reveal_item].
@export var eyes: Node3D
## Carried = 1 swing kills real one (FDD world rules: iron vs fairies). ∅ = off.
@export var weakness_item: ItemData
## Carried = fakes lose [member eyes], but real ones notice from [member reveal_chase_range]. ∅ = off.
@export var reveal_item: ItemData
## [member chase_range] while player carries [member reveal_item], in metres.
@export var reveal_chase_range: float = 16.0
## Highest sanity zone it gets faster in (FDD: sanity affects combat?).
@export var low_sanity_zone: int = 1
## [member speed] multiplier at/below [member low_sanity_zone].
@export var low_sanity_speed_scale: float = 1.5

var _player: Node3D
var _api: PlayerApi
var _hits_left: int
var _has_weakness: bool = false
var _is_revealed: bool = false


func _enter_tree() -> void:
	# fakes too: they look same ∴ player fears them same, see ThreatFeedbackComponent
	add_to_group(ThreatFeedbackComponent.ENEMY_GROUP_DEFAULT)


func _ready() -> void:
	super._ready()
	_player = get_tree().get_first_node_in_group(PlayerApi.GROUP) as Node3D
	_api = PlayerApi.find_local_player_api(get_tree())
	if not _player or not _api.sanity or not _api.inventory or not touch_area or not eyes:
		Log.error("%s: needs 3D player w/ sanity + inventory, touch_area + eyes" % name)
		set_physics_process(false)
		return
	_hits_left = hits
	finished.connect(_on_swung_at)
	touch_area.body_entered.connect(_on_touched)
	_api.inventory.changed.connect(_on_inventory_changed)
	_on_inventory_changed()


func _physics_process(delta: float) -> void:
	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var reach: float = reveal_chase_range if _is_revealed else chase_range
	if to_player.length() > reach or to_player.is_zero_approx():
		return
	var step: float = speed * (low_sanity_speed_scale if _api.sanity.zone <= low_sanity_zone else 1.0) * delta
	global_position += to_player.normalized() * minf(step, to_player.length())
	ThingBehavior.face_horizontally(self, _player.global_position)


func _on_swung_at(_by: PlayerApi) -> void:
	_hits_left -= hits if _has_weakness else 1
	if is_fake or _hits_left <= 0:
		queue_free()
		return
	_knock_back_from_player()


func _on_touched(body: Node3D) -> void:
	if body != _player:
		return
	if is_fake:
		queue_free()
		return
	_api.take_sanity_damage(touch_sanity)
	_knock_back_from_player()


func _on_inventory_changed() -> void:
	_has_weakness = weakness_item != null and _api.has_item(weakness_item.get_item_id())
	_is_revealed = reveal_item != null and _api.has_item(reveal_item.get_item_id())
	eyes.visible = not (is_fake and _is_revealed)


func _knock_back_from_player() -> void:
	var away: Vector3 = global_position - _player.global_position
	away.y = 0.0
	global_position += away.normalized() * knockback
