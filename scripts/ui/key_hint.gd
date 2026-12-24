# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Keys + what they do for [HintZone] player is in, until player presses one of them/walks out.
## Hidden during dialogue ∵ balloon covers it + keys that pick answers would teach it.
## @experimental: Placeholder look until art direction is decided.
class_name KeyHint
extends HBoxContainer

@export var icon_size: Vector2 = Vector2(56, 56)
@export var icon_mapper: InputIconMapper
## Icons go here.
@export var keys: HBoxContainer
@export var label: Label

var _zone: HintZone
var _is_dialogue_running: bool = false


func _ready() -> void:
	hide()
	if not icon_mapper or not keys or not label:
		Log.error("%s: needs icon_mapper, keys + label" % name)
		return
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	for zone: HintZone in get_tree().get_nodes_in_group(HintZone.GROUP):
		zone.player_entered.connect(_on_player_entered)
		zone.player_exited.connect(_on_player_exited)


# _input ∵ player reads same keys, hint only watches ∴ never handles them
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and _zone.is_hint_event(event):
		_zone.mark_done()
		_hide_hint()


func _on_player_entered(zone: HintZone) -> void:
	if zone.is_done():
		return
	_zone = zone
	for old_hint: Node in keys.get_children():
		old_hint.queue_free()
	ControlsList.add_key_hints(keys, zone.actions, icon_mapper, icon_size)
	label.text = zone.label
	_update_hint_visibility()


func _on_player_exited(zone: HintZone) -> void:
	if zone == _zone:
		_hide_hint()


func _on_dialogue_started(_resource: DialogueResource) -> void:
	_is_dialogue_running = true
	_update_hint_visibility()


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	_is_dialogue_running = false
	_update_hint_visibility()


func _hide_hint() -> void:
	_zone = null
	_update_hint_visibility()


func _update_hint_visibility() -> void:
	visible = _zone != null and not _is_dialogue_running
