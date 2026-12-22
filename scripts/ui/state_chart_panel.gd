# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Addon state chart debugger for local player, shown w/ [code]DebugMenu[/code] (F3).
class_name StateChartPanel
extends "res://addons/godot_state_charts/utilities/state_chart_debugger.gd"

var _watched_player: Node


func _ready() -> void:
	super()
	DebugMenu.visibility_changed.connect(_on_debug_menu_visibility_changed)
	_on_debug_menu_visibility_changed()


func _process(delta: float) -> void:
	# respawn/level change while shown
	if not is_instance_valid(_watched_player):
		_watch_local_player()
	super(delta)


func _on_debug_menu_visibility_changed() -> void:
	# setter shows/hides + starts/stops processing
	enabled = DebugMenu.visible
	if enabled:
		_watch_local_player()


func _watch_local_player() -> void:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	var player: Node = api.body if api else null
	# debug_node(null) turns debugger off
	if player and debug_node(player):
		_watched_player = player
