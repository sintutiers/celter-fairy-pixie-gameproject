# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Debug commands for [LimboConsole]. Autoload.
## Player commands go through [PlayerApi] ∴ they work for 2D + 3D player.
## Also checks every .dialogue file on startup for unknown item + quest ids, unclosed
## option conditions, fact keys w/o prefix + unknown tags, see [method check_dialogue_files]. Same for broken
## item + quest .tres, see [method check_content_files]. test_content.gd runs both ∴ CI fails on them too.
##
## [LimboConsole] silently fails to register bare callable, command name
## must be passed as second argument even when function name matches.
##
## Adds [StateChartPanel] to [code]DebugMenu[/code] ∴ F3 shows player state chart too.
## W/ Debug > Visible Collision Shapes on, colors area shapes by purpose, see [constant COLLISION_COLORS].
## Gives [code]DebugMenu[/code] [constant DEV_THEME] ∴ dev UI keeps plain font, game uses dialogue font.
extends Node

## Added to [code]DebugMenu[/code] on start, see [StateChartPanel].
const STATE_CHART_PANEL_SCENE: PackedScene = preload("res://scenes/game/hud/state_chart_panel.tscn")
## Plain font for dev facing UI, project theme gives everything else dialogue font.
const DEV_THEME: Theme = preload("res://content/themes/dev_theme.tres")
## Visible Collision Shapes color /purpose, see [method get_collision_purpose].
## Other shapes keep project color (debug/shapes/collision/shape_color).
const COLLISION_COLORS: Dictionary[StringName, Color] = {
	&"dialogue": Color(1.0, 0.85, 0.1, 0.35),
	&"interaction": Color(1.0, 0.5, 0.1, 0.35),
	&"explanation": Color(0.2, 0.5, 1.0, 0.2),
	&"sanctuary": Color(0.2, 0.9, 0.4, 0.25),
	&"sanity_drain": Color(1.0, 0.15, 0.15, 0.25),
	&"camera": Color(0.7, 0.3, 1.0, 0.2),
}

## On = [ExplainFeed] shows what dialogue + pickups did, design notes + why
## options are locked. Not saved, off on every start.
var is_explaining: bool = false
## On = mouse turns camera all the way around, see [CameraMouseLean]. Not saved, off on every start.
var is_free_looking: bool = false

# component toggle_sanity_drain paused ∴ same one gets resumed
var _drain_paused_sanity: SanityComponent


func _ready() -> void:
	LimboConsole.register_command(give_item, "give", "Gives an item. Usage: give <item_id> <count>")
	LimboConsole.register_command(
		set_sanity,
		"sanity",
		"Sets player sanity. Usage: sanity <value>",
	)
	LimboConsole.register_command(use_item, "use", "Uses a carried item. Usage: use <item_id>")
	LimboConsole.register_command(toggle_explain, "explain", "Toggles explaining what dialogue and pickups did.")
	LimboConsole.register_command(toggle_free_look, "freelook", "Toggles turning the camera around with the mouse.")
	LimboConsole.register_command(toggle_sanity_drain, "drain", "Toggles sanity drain of the current player.")
	LimboConsole.register_command(set_fact, "fact", "Sets a fact, lists all without one. Usage: fact <key> <value>")
	LimboConsole.register_command(load_level, "level", "Loads a level, lists all without one. Usage: level <number>")
	LimboConsole.register_command(set_time_scale, "timescale", "Sets game speed, 1 is normal. Usage: timescale <value>")
	LimboConsole.register_command(show_save_file, "savefile", "Shows the save file in the file manager.")
	LimboConsole.add_argument_autocomplete_source("give", 0, _get_all_item_ids)
	LimboConsole.add_argument_autocomplete_source("use", 0, _get_all_item_ids)
	if get_tree().debug_collisions_hint:
		get_tree().node_added.connect(_on_node_added_color_collision_shape)
	# DebugMenu is addon scene ∴ panel is added from here, not saved in it
	DebugMenu.add_child.call_deferred(STATE_CHART_PANEL_SCENE.instantiate())
	var debug_menu_control: Control = DebugMenu.get_node_or_null(^"DebugMenu") as Control
	if debug_menu_control:
		debug_menu_control.theme = DEV_THEME
	else:
		Log.error("DebugMenu autoload has no DebugMenu Control, F3 menu shows dialogue font")
	# exported builds hold no .dialogue source, only compiled resources
	if OS.has_feature("editor"):
		check_dialogue_files()
		check_content_files()


#region Commands
## Gives [param count] of item w/ [param id]. Id is .tres file name,
## same as in .dialogue files, see [method ItemData.load_item_by_id].
func give_item(id: String, count: int = 1) -> void:
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if api.add_item(id, count):
		LimboConsole.info("+%d %s" % [count, id])
	else:
		LimboConsole.error("could not give %d %s, see the errors above" % [count, id])


## Uses carried item w/ [param id], see [method InventoryComponent.use_inventory_item].
## Only way to use item until there is inventory UI.
func use_item(id: String) -> void:
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if api.use_item(id):
		LimboConsole.info("used %s" % id)
	else:
		LimboConsole.error("could not use %s, is it carried?" % id)


## Sets sanity meter to [param value], clamped to [member SanityComponent.max_sanity].
func set_sanity(value: float) -> void:
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if not api.sanity:
		LimboConsole.error("player has no SanityComponent")
		return
	api.sanity.set_current_sanity_value(value)
	LimboConsole.info("sanity %.0f/%.0f" % [api.sanity.value, api.sanity.max_sanity])


## Flips [member is_explaining].
func toggle_explain() -> void:
	is_explaining = not is_explaining
	LimboConsole.info("explain %s" % ("on" if is_explaining else "off"))


## Flips [member is_free_looking]. Captures mouse while on ∴ it turns w/o hitting screen edge.
func toggle_free_look() -> void:
	is_free_looking = not is_free_looking
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if is_free_looking else Input.MOUSE_MODE_VISIBLE
	LimboConsole.info("free look %s" % ("on" if is_free_looking else "off"))


## Pauses sanity drain of current player/resumes it when paused by this.
## New player after respawn/level change drains again.
func toggle_sanity_drain() -> void:
	if is_instance_valid(_drain_paused_sanity):
		_drain_paused_sanity.resume_sanity_drain()
		_drain_paused_sanity = null
		LimboConsole.info("sanity drain on")
		return
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if not api.sanity:
		LimboConsole.error("player has no SanityComponent")
		return
	api.sanity.pause_sanity_drain()
	_drain_paused_sanity = api.sanity
	LimboConsole.info("sanity drain off")


## Sets fact [param key], see [method GameState.set_fact]. Lists every fact w/o key.
## [param value] true, false/whole number is saved as that, anything else as text.
func set_fact(key: String = "", value: String = "true") -> void:
	if not GameState.has_game_state():
		LimboConsole.error("no save data, start from the main menu once")
		return
	if key == "":
		var facts: Dictionary[String, Variant] = GameState.get_all_facts()
		for listed: String in facts:
			LimboConsole.info("%s = %s" % [listed, facts[listed]])
		return
	var parsed: Variant = value
	if value == "true" or value == "false":
		parsed = value == "true"
	elif value.is_valid_int():
		parsed = value.to_int()
	GameState.set_fact(key, parsed)
	LimboConsole.info("%s = %s" % [key, parsed])


## Loads level [param number] from list of [LevelManager], 1 = first. Lists them w/o valid number.
## Number + not name, level file names hold spaces.
func load_level(number: int = 0) -> void:
	var scene: Node = get_tree().current_scene
	var manager: LevelManager = Component.find_descendant_of_type(scene, LevelManager) if scene else null
	if not manager or not manager.scene_lister:
		LimboConsole.error("no LevelManager in this scene, start from the main menu")
		return
	var levels: Array[String] = manager.scene_lister.files
	if number < 1 or number > levels.size():
		for index: int in levels.size():
			LimboConsole.info("%d %s" % [index + 1, levels[index].get_file().get_basename()])
		return
	manager.load_level(levels[number - 1])


## Sets [member Engine.time_scale], below 1 is slow motion.
func set_time_scale(value: float = 1.0) -> void:
	if value <= 0.0:
		LimboConsole.error("timescale must be above 0")
		return
	Engine.time_scale = value
	LimboConsole.info("timescale %s" % value)


## Opens folder of [member GameState.save_path] w/ file selected.
func show_save_file() -> void:
	var path: String = ProjectSettings.globalize_path(GameState.save_path)
	if OS.shell_show_in_file_manager(path) == OK:
		LimboConsole.info(path)
	else:
		LimboConsole.error("could not show %s" % path)
#endregion


# looked up /command, cached one goes stale on respawn/level change
func _get_player_api() -> PlayerApi:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api:
		LimboConsole.error("no player in the scene")
	return api


# autocomplete for give + use: every .tres in ItemData.DIR, by id
func _get_all_item_ids() -> Array[String]:
	var ids: Array[String] = []
	# not DirAccess: in export it lists PCK contents, not original file names
	for file: String in ResourceLoader.list_directory(ItemData.DIR):
		if file.get_extension() == "tres":
			ids.append(file.get_basename())
	return ids


#region Collision colors
## Purpose of [param shape] for [constant COLLISION_COLORS] by area it belongs to,
## &"" = not one of them, keeps project color.
static func get_collision_purpose(shape: CollisionShape3D) -> StringName:
	var area: Area3D = shape.get_parent() as Area3D
	if not area:
		return &""
	if area is ExplanationZone:
		return &"explanation"
	if area is CameraZone:
		return &"camera"
	if area is SanityArea:
		return &"sanity_drain" if (area as SanityArea).extra_drain_per_second > 0.0 else &"sanctuary"
	var thing: InteractableThing = InteractableThing.get_interactable_from_zone(area)
	if thing:
		return &"dialogue" if thing.dialogue else &"interaction"
	return &""


func _on_node_added_color_collision_shape(node: Node) -> void:
	# deferred ∵ thing marks its zone in own _ready, after shape entered tree
	if node is CollisionShape3D:
		_color_collision_shape.call_deferred(node)


func _color_collision_shape(shape: CollisionShape3D) -> void:
	if not is_instance_valid(shape):
		return
	var purpose: StringName = get_collision_purpose(shape)
	if purpose in COLLISION_COLORS:
		shape.debug_color = COLLISION_COLORS[purpose]
#endregion


#region Dialogue check
## Pushes error for every unknown item/quest id, unclosed option condition, fact key
## that is not [code]<who>.<what>[/code] + tag not in [constant DialogueBalloon.TAGS] in .dialogue files.
## Literal ids + keys only.
## Returns problem count, 0 = all fine.
func check_dialogue_files() -> int:
	# typo in .dialogue id only fails once line is reached ∴ rare branches slip through testing
	var id_call_pattern: RegEx = RegEx.create_from_string(
		"\\b(add_item|remove_item|has_item|use_item|get_quest_stage|is_quest_started|is_quest_done|advance_quest)\\(\\s*\"([^\"]*)\"",
	)
	# option condition must end in " /]", plain "]" compiles but shows as text + is never checked
	var unclosed_condition_pattern: RegEx = RegEx.create_from_string("(?m)^\\s*- .*\\[if [^\\]]*[^/]\\]$")
	# facts have no list ∴ only shape is checked: key starts w/ who wrote it
	var fact_call_pattern: RegEx = RegEx.create_from_string("\\b(get_fact|set_fact)\\(\\s*\"([^\"]*)\"")
	var fact_key_pattern: RegEx = RegEx.create_from_string("^[a-z0-9_]+\\.[a-z0-9_.]+$")
	# unknown tag shows line w/o effect, nothing else notices
	var tags_pattern: RegEx = RegEx.create_from_string("\\[#([^\\]]*)\\]")
	var problem_count: int = 0
	for path: String in find_dialogue_files("res://"):
		var text: String = FileAccess.get_file_as_string(path)
		for found: RegExMatch in unclosed_condition_pattern.search_all(text):
			Log.error("%s:%d: option condition must end in \" /]\"" % [path, _get_line_number(text, found)])
			problem_count += 1
		for found: RegExMatch in id_call_pattern.search_all(text):
			var id: String = found.get_string(2)
			var directory: String = QuestData.DIR if "quest" in found.get_string(1) else ItemData.DIR
			if ResourceLoader.exists("%s%s.tres" % [directory, id]):
				continue
			Log.error(
				"%s:%d: %s(\"%s\") but %s%s.tres does not exist"
				% [path, _get_line_number(text, found), found.get_string(1), id, directory, id],
			)
			problem_count += 1
		for found: RegExMatch in fact_call_pattern.search_all(text):
			if fact_key_pattern.search(found.get_string(2)):
				continue
			Log.error(
				"%s:%d: fact \"%s\" must be <who>.<what>, lowercase, e.g. choice.helped_teto"
				% [path, _get_line_number(text, found), found.get_string(2)],
			)
			problem_count += 1
		for found: RegExMatch in tags_pattern.search_all(text):
			# [#a, #b=value] = tags a + b
			for tag: String in found.get_string(1).split(","):
				var tag_name: String = tag.strip_edges().trim_prefix("#").get_slice("=", 0)
				if tag_name in DialogueBalloon.TAGS:
					continue
				Log.error(
					"%s:%d: tag \"%s\" not in DialogueBalloon.TAGS %s"
					% [path, _get_line_number(text, found), tag_name, DialogueBalloon.TAGS],
				)
				problem_count += 1
	return problem_count


func _get_line_number(text: String, found: RegExMatch) -> int:
	return text.count("\n", 0, found.get_start()) + 1


## Every .dialogue file below [param directory], addons skipped (only example dialogue there).
func find_dialogue_files(directory: String) -> PackedStringArray:
	# DirAccess skips hidden folders ∴ .godot + worktree copies are not read
	var files: PackedStringArray = PackedStringArray()
	for folder: String in DirAccess.get_directories_at(directory):
		if folder != "addons":
			files.append_array(find_dialogue_files(directory.path_join(folder)))
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() == "dialogue":
			files.append(directory.path_join(file))
	return files
#endregion


#region Content check
## Pushes error for every item + quest .tres that is wrong type, item w/ missing
## [member ItemData.use_dialogue_cue] + quest w/o title/stages. Returns problem count, 0 = all fine.
func check_content_files() -> int:
	# broken .tres only fails once dialogue/pickup reaches it ∴ all are checked
	var problem_count: int = 0
	for id: String in _get_all_item_ids():
		var item: ItemData = ItemData.load_item_by_id(id)
		if not item:
			Log.error("%s%s.tres is not ItemData" % [ItemData.DIR, id])
			problem_count += 1
		elif item.use_dialogue and item.use_dialogue_cue not in item.use_dialogue.get_cues():
			Log.error(
				"%s: use_dialogue_cue \"%s\" not in %s"
				% [item.resource_path, item.use_dialogue_cue, item.use_dialogue.resource_path],
			)
			problem_count += 1
	for file: String in ResourceLoader.list_directory(QuestData.DIR):
		if file.get_extension() != "tres":
			continue
		var quest: QuestData = QuestData.load_quest_by_id(file.get_basename())
		if not quest:
			Log.error("%s%s is not QuestData" % [QuestData.DIR, file])
			problem_count += 1
		elif quest.title == "" or quest.stages.is_empty():
			# ∅ stages = first advance_quest finishes it
			Log.error("%s needs title + at least 1 stage" % quest.resource_path)
			problem_count += 1
	return problem_count
#endregion
