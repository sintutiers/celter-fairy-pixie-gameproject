# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Area that shows key hint ([KeyHint], HUD) while player is inside, until player presses one of
## its actions there. Learned is saved /label ∴ each hint shows until done once, whole game.
## Story levels use it for controls instead of [ExplanationZone] popups.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player"), see [PlayerZone].
class_name HintZone
extends PlayerZone

signal player_entered(zone: HintZone)
signal player_exited(zone: HintZone)
## Emitted when player pressed one of its actions in it, w/ or w/o game state.
signal learned(zone: HintZone)

## Every zone joins it on enter tree ∴ [KeyHint] finds all of them in its _ready.
const GROUP: StringName = &"hint_zones"

## Space separated input actions, keys shown joined like [ControlsList]: "move_up move_left move_down move_right".
@export var actions: String = ""
## What keys do, shown after them: "crouch". Lowercase a-z, 0-9 + spaces ∵ it names learned fact.
@export var label: String = ""


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	super()
	if actions == "" or not SaveKeys.is_valid_id(label.replace(" ", "_")):
		Log.error("%s: needs actions + label of lowercase a-z, 0-9 + spaces" % name)


## [code]hint.<label>_done[/code], spaces > _.
func get_done_fact_key() -> String:
	return SaveKeys.HINT_DONE_FACT % label.replace(" ", "_")


func is_done() -> bool:
	return GameState.get_fact(get_done_fact_key())


## Saves hint learned. ∅ w/o game state.
func mark_done() -> void:
	if GameState.has_game_state():
		GameState.set_fact(get_done_fact_key())
	learned.emit(self)


func is_hint_event(event: InputEvent) -> bool:
	for action_name: String in actions.split(" "):
		if event.is_action_pressed(action_name):
			return true
	return false


func _on_player_entered(_body: Node3D, _api: PlayerApi) -> void:
	player_entered.emit(self)


func _on_player_exited(_body: Node3D, _api: PlayerApi) -> void:
	player_exited.emit(self)
