# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Keys + what they do for [HintZone] player is in, e.g. "Ctrl  crouch". Hides when player presses
## one of them (zone saves it learned)/walks out, learned zones show ∅. HUD widget, works alone.
## Keys read on show ∴ remap shows at once.
## @experimental: Placeholder look until art direction is decided.
class_name KeyHint
extends Label

var _zone: HintZone


func _ready() -> void:
	hide()
	for zone: HintZone in get_tree().get_nodes_in_group(HintZone.GROUP):
		zone.player_entered.connect(_on_player_entered)
		zone.player_exited.connect(_on_player_exited)


# _input ∵ player reads same keys, hint only watches ∴ never handles them
func _input(event: InputEvent) -> void:
	if _zone and _zone.is_hint_event(event):
		_zone.mark_done()
		_hide_hint()


func _on_player_entered(zone: HintZone) -> void:
	if zone.is_done():
		return
	_zone = zone
	text = "%s  %s" % [ControlsLabel.get_keys_text(zone.actions), zone.label]
	show()


func _on_player_exited(zone: HintZone) -> void:
	if zone == _zone:
		_hide_hint()


func _hide_hint() -> void:
	_zone = null
	hide()
