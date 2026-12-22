# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Multiplayer through SpacetimeDB, 1 [RemotePlayer] /net_player row of other players.
## Failed connection is reported once + game keeps running offline. [code]-- --offline[/code] skips connecting, so do GUT runs.
## ⚠ [code]SpacetimeDB.Faerie[/code] + [code]FaerieNetPlayer[/code] are generated from module in server/,
## regenerate schema after changing it.
extends Node

const HOST: String = "https://maincloud.spacetimedb.com"
const MODULE_NAME: String = "faerie"
const REMOTE_SCENE: PackedScene = preload("res://scenes/game/remote_player.tscn")
const REMOTE_SCENE_2D: PackedScene = preload("res://scenes/game/remote_player_2d.tscn")

var _module: FaerieModuleClient
# row carries no dimension ∴ remotes are shown like local player
var _is_local_player_2d: bool = false
# hex identity ∵ PackedByteArray is poor dictionary key
var _remotes: Dictionary[String, RemotePlayer] = { }
# socket stays connected while closing ∴ sends stop + its close isnt reported as error
var _is_leaving: bool = false


func _ready() -> void:
	_module = SpacetimeDB.Faerie
	if "--offline" in OS.get_cmdline_user_args() or _is_gut_run():
		return
	_module.connected.connect(_on_connected)
	_module.disconnected.connect(_on_disconnected)
	_module.connection_error.connect(_on_connection_error)
	var options: SpacetimeDBConnectionOptions = SpacetimeDBConnectionOptions.new()
	# fresh identity /run ∴ two clients on one machine dont share row
	options.one_time_token = true
	# web has ∅ threads, sdk would push_error + turn it off itself
	options.threading = OS.has_feature("threads")
	_module.connect_db(HOST, MODULE_NAME, options)


# leave cleanly ∴ server drops our row at once
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _module.is_connected_db():
		_is_leaving = true
		_module.disconnect_db()


## Does ∅ while disconnected. 2D position has z = 0.
func send_local_player_state(position: Vector3, flip_h: bool, animation: StringName, is_2d: bool = false) -> void:
	_is_local_player_2d = is_2d
	if _is_leaving or not _module.is_connected_db():
		return
	var reducer_call: SpacetimeDBReducerCall = _module.reducers.update_net_player(position.x, position.y, position.z, flip_h, String(animation), GameState.get_current_level_path())
	if reducer_call.error != OK:
		Log.error("net: update_net_player was not sent (%s)" % error_string(reducer_call.error))
		return
	reducer_call.on_error.connect(_on_reducer_error)


func _on_connected(_identity: PackedByteArray, _token: String) -> void:
	var mods_call: SpacetimeDBReducerCall = _module.reducers.set_net_mods(ModLoader.get_mod_list_key())
	if mods_call.error != OK:
		Log.error("net: set_net_mods was not sent (%s)" % error_string(mods_call.error))
	else:
		mods_call.on_error.connect(_on_reducer_error)
	var subscription: SpacetimeDBSubscription = _module.subscribe(["SELECT * FROM net_player", "SELECT * FROM net_mod_list"])
	if subscription.error != OK:
		Log.error("net: subscribe failed (%s)" % error_string(subscription.error))
		return
	subscription.applied.connect(_on_subscription_applied)


func _on_disconnected() -> void:
	if not _is_leaving:
		Log.warn("net: disconnected")
	for id: String in _remotes.keys():
		_release_remote_player(id)


func _on_connection_error(code: int, reason: String) -> void:
	if _is_leaving:
		return
	Log.error("net: connection failed (%d): %s" % [code, reason])


func _on_reducer_error(message: String) -> void:
	Log.error("net: reducer failed: %s" % message)


# local db only guaranteed once subscription is applied
# register before iterating ∴ no row is missed, applying one twice is fine
func _on_subscription_applied() -> void:
	var table: FaerieNetPlayerTable = _module.db.net_player
	table.on_insert(_apply_net_player_row)
	table.on_update(_on_net_player_row_updated)
	table.on_delete(_on_net_player_row_deleted)
	for row: FaerieNetPlayer in table.iter():
		_apply_net_player_row(row)
	var mod_table: FaerieNetModListTable = _module.db.net_mod_list
	mod_table.on_insert(_check_net_mod_list)
	mod_table.on_update(_on_net_mod_list_updated)
	for row: FaerieNetModList in mod_table.iter():
		_check_net_mod_list(row)


func _on_net_mod_list_updated(_previous: FaerieNetModList, row: FaerieNetModList) -> void:
	_check_net_mod_list(row)


# other mods = other items/levels/rules ∴ what each sees may not match
func _check_net_mod_list(row: FaerieNetModList) -> void:
	var own_mods: String = ModLoader.get_mod_list_key()
	if row.identity == _module.get_local_identity() or row.mods == own_mods:
		return
	var theirs: PackedStringArray = row.mods.split(",", false)
	var mine: PackedStringArray = own_mods.split(",", false)
	var only_theirs: PackedStringArray = PackedStringArray(Array(theirs).filter(func(mod: String) -> bool: return mod not in mine))
	var only_mine: PackedStringArray = PackedStringArray(Array(mine).filter(func(mod: String) -> bool: return mod not in theirs))
	Log.warn("net: player %s has other mods, only they have %s, only you have %s" % [row.identity.hex_encode().left(8), only_theirs, only_mine])


func _on_net_player_row_updated(_previous: FaerieNetPlayer, row: FaerieNetPlayer) -> void:
	_apply_net_player_row(row)


func _on_net_player_row_deleted(row: FaerieNetPlayer) -> void:
	var id: String = row.identity.hex_encode()
	if _remotes.has(id):
		_release_remote_player(id)


func _apply_net_player_row(row: FaerieNetPlayer) -> void:
	if row.identity == _module.get_local_identity():
		return
	var id: String = row.identity.hex_encode()
	var scene: PackedScene = REMOTE_SCENE_2D if _is_local_player_2d else REMOTE_SCENE
	var remote: RemotePlayer = _remotes.get(id)
	# local player changed dimension since this remote was made
	if remote and remote.scene_file_path != scene.resource_path:
		_release_remote_player(id)
		remote = null
	if not remote:
		remote = _spawn_remote_player(scene)
		if not remote:
			return
		_remotes[id] = remote
	remote.apply_net_player_row(row)


func _spawn_remote_player(scene: PackedScene) -> RemotePlayer:
	var node: Node = scene.instantiate()
	var remote: RemotePlayer = node as RemotePlayer
	if not remote:
		Log.error("net: %s root is not a RemotePlayer" % scene.resource_path)
		node.free()
		return null
	add_child(remote)
	return remote


func _release_remote_player(id: String) -> void:
	_remotes[id].queue_free()
	_remotes.erase(id)


# editor GUT panel plays run_from_editor.tscn, CI runs gut_cmdln.gd ∴ tests never reach maincloud
func _is_gut_run() -> bool:
	for argument: String in OS.get_cmdline_args():
		if "addons/gut/" in argument:
			return true
	return false
