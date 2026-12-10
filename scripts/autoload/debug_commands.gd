# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Debug commands for [code]LimboConsole[/code]. Autoload.
## Player commands go through [PlayerApi] ∴ they work for 2D + 3D player.
## Runs [ContentChecks] on startup from editor ∴ broken .dialogue + .tres error on first run.
##
## [code]LimboConsole[/code] silently fails to register bare callable, command name
## must be passed as second argument even when function name matches.
##
## Adds [StateChartPanel] to [code]DebugMenu[/code] ∴ F3 shows player state chart too.
## W/ Debug > Visible Collision Shapes on, colors area shapes by purpose, see COLLISION_COLORS.
## Gives [code]DebugMenu[/code] DEV_THEME ∴ dev UI keeps plain font, game uses dialogue font.
extends Node

## Added to [code]DebugMenu[/code] on start, see [StateChartPanel].
const STATE_CHART_PANEL_SCENE: PackedScene = preload("res://scenes/game/hud/state_chart_panel.tscn")
## Plain font for dev facing UI, project theme gives everything else dialogue font.
const DEV_THEME: Theme = preload("res://content/themes/dev_theme.tres")
## Where modexport writes zips.
const MOD_EXPORT_DIR: String = "user://mod_exports/"
## Visible Collision Shapes color /purpose, see get_collision_purpose.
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
# "<profile id>" > field > value set w/ profile command this session, written by profile save
var _tuned_profile_values: Dictionary[String, Dictionary] = {}


func _ready() -> void:
	_register_console_commands()
	if get_tree().debug_collisions_hint:
		get_tree().node_added.connect(_on_node_added_color_collision_shape)
	_add_state_chart_panel_to_debug_menu()
	# exported builds hold no .dialogue source, only compiled resources
	if OS.has_feature("editor"):
		ContentChecks.check_dialogue_files()
		ContentChecks.check_content_files()
		ContentChecks.check_journal_files()
		ContentChecks.check_archive_use()


#region Commands
## Gives count of item w/ id. Id is .tres file name,
## same as in .dialogue files, see [method ItemData.load_item_by_id].
func give_item(id: String, count: int = 1) -> void:
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if api.add_item(id, count):
		LimboConsole.info("+%d %s" % [count, id])
	else:
		LimboConsole.error("could not give %d %s, see the errors above" % [count, id])


## Uses carried item w/ id, see [method InventoryComponent.use_inventory_item].
## Only way to use item until there is inventory UI.
func use_item(id: String) -> void:
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if api.use_item(id):
		LimboConsole.info("used %s" % id)
	else:
		LimboConsole.error("could not use %s, is it carried?" % id)


## Sets sanity meter to value, clamped to [member SanityComponent.max_sanity].
func set_player_sanity(value: float) -> void:
	var api: PlayerApi = _get_player_api()
	if not api:
		return
	if not api.sanity:
		LimboConsole.error("player has no SanityComponent")
		return
	api.sanity.value = value
	LimboConsole.info("sanity %.0f/%.0f" % [api.sanity.value, api.sanity.max_sanity])


func toggle_explain() -> void:
	is_explaining = not is_explaining
	LimboConsole.info("explain %s" % ("on" if is_explaining else "off"))


## Captures mouse while on ∴ it turns w/o hitting screen edge.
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


## Sets fact key, see [method GameState.set_fact]. Lists every fact w/o key.
## value true, false/whole number is saved as that, anything else as text.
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


## Loads level number from list of [LevelManager], 1 = first. Lists them w/o valid number.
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


## Tuning by hand while playing ([Profile]): ∅ = list ids, id = its values, id field value = set live.
## dump = every value commented out in [constant ModLoader.USER_TUNING_DEFAULTS_FILE],
## save = this sessions tweaks into [constant ModLoader.USER_TUNING_FILE] ∴ they stay after restart.
func tune_profile(id: String = "", field: String = "", value: String = "") -> void:
	match id:
		"":
			LimboConsole.info(", ".join(PackedStringArray(ModLoader.get_content_ids(ModLoader.PROFILE_KIND))))
			return
		"dump":
			if ModLoader.write_profile_values(ModLoader.USER_TUNING_DEFAULTS_FILE, true):
				LimboConsole.info(ProjectSettings.globalize_path(ModLoader.USER_TUNING_DEFAULTS_FILE))
			return
		"save":
			_save_tuned_profile_values()
			return
	var path: String = ModLoader.get_content_path(ModLoader.PROFILE_KIND, id)
	if path == "":
		LimboConsole.error("no profile %s, profile lists them" % id)
		return
	var profile: Profile = load(path) as Profile
	if field == "":
		for property: Dictionary in profile.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				LimboConsole.info("%s = %s" % [property["name"], profile.get(property["name"])])
		return
	var parsed: Variant = _parse_console_value_like(profile.get(field), value)
	if parsed != null and ModLoader.set_profile_value(id, field, parsed):
		if not _tuned_profile_values.has(id):
			_tuned_profile_values[id] = {}
		_tuned_profile_values[id][field] = parsed
		LimboConsole.info("%s.%s = %s, profile save keeps it" % [id, field, parsed])


## Zips loaded mod to MOD_EXPORT_DIR for players + Thunderstore: mod files + [code]manifest.json[/code],
## README.md + icon.png (from mod folder) at root. Data mod = raw files of its folder. Code mod = every
## file of godot_export_zip: Godot Export PCK/ZIP w/ only mod folder selected, *.cfg in include filter +
## game folders (scripts/*, scenes/*, addons/*, mods/core/* ...) in exclude filter ∵ export adds
## dependencies ∴ Godot puts imported textures/sounds/models in. Editor only ∵ needs mod sources.
func export_mod(mod_id: String, godot_export_zip: String = "") -> void:
	var manifest: ModManifest = ModLoader.get_manifest(mod_id)
	if not _can_export_mod(mod_id, manifest, godot_export_zip):
		return
	DirAccess.make_dir_recursive_absolute(MOD_EXPORT_DIR)
	var zip_path: String = "%s%s-%s-%s.zip" % [MOD_EXPORT_DIR, manifest.mod_namespace, manifest.id, manifest.version]
	var zip: ZIPPacker = ZIPPacker.new()
	if zip.open(zip_path) != OK:
		LimboConsole.error("could not write %s" % zip_path)
		return
	_add_file_to_zip(zip, "manifest.json", JSON.stringify(manifest.to_thunderstore_manifest(), "\t").to_utf8_buffer())
	for root_file: String in ["README.md", "icon.png"]:
		_add_file_to_zip(zip, root_file, FileAccess.get_file_as_bytes(manifest.folder + root_file))
	if manifest.is_data:
		for path: String in GeneralMods.list_files(manifest.folder):
			_add_file_to_zip(zip, GeneralMods.get_zip_prefix(manifest) + path.trim_prefix(manifest.folder), FileAccess.get_file_as_bytes(path))
	else:
		var godot_zip: ZIPReader = ZIPReader.new()
		godot_zip.open(godot_export_zip)
		for path: String in godot_zip.get_files():
			if not path.ends_with("/"):
				_add_file_to_zip(zip, path, godot_zip.read_file(path))
		godot_zip.close()
	zip.close()
	LimboConsole.info(ProjectSettings.globalize_path(zip_path))
#endregion


# prints why not to console
func _can_export_mod(mod_id: String, manifest: ModManifest, godot_export_zip: String) -> bool:
	if not manifest or manifest.zip_path != "":
		LimboConsole.error("no loaded mod %s w/ folder" % mod_id)
		return false
	if not OS.has_feature("editor"):
		LimboConsole.error("modexport only works when run from editor")
		return false
	for required: String in ["README.md", "icon.png"]:
		if not FileAccess.file_exists(manifest.folder + required):
			LimboConsole.error("%s needs %s for Thunderstore" % [manifest.folder, required])
			return false
	if manifest.is_data:
		return true
	var exported: ModManifest = GeneralMods.read_zip_mod(godot_export_zip)
	if not exported or exported.id != mod_id:
		LimboConsole.error("code mod needs Godot export zip of %s, see error above" % mod_id)
		return false
	return true


func _register_console_commands() -> void:
	LimboConsole.register_command(give_item, "give", "Gives an item. Usage: give <item_id> <count>")
	LimboConsole.register_command(
		set_player_sanity,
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
	LimboConsole.register_command(
		tune_profile,
		"profile",
		"Lists profiles, shows/sets a value live, dump = all values to a file, save = keep tweaks. Usage: profile <id|dump|save> <field> <value>",
	)
	LimboConsole.add_argument_autocomplete_source("profile", 0, func() -> Array[String]: return ModLoader.get_content_ids(ModLoader.PROFILE_KIND))
	LimboConsole.register_command(
		export_mod,
		"modexport",
		"Zips a loaded mod for players + Thunderstore, code mods from a Godot Export PCK/ZIP. Usage: modexport <mod_id> <godot export zip>",
	)
	LimboConsole.add_argument_autocomplete_source("give", 0, ContentChecks.get_all_item_ids)
	LimboConsole.add_argument_autocomplete_source("use", 0, ContentChecks.get_all_item_ids)


func _add_state_chart_panel_to_debug_menu() -> void:
	# DebugMenu is addon scene ∴ panel is added from here, not saved in it
	DebugMenu.add_child.call_deferred(STATE_CHART_PANEL_SCENE.instantiate())
	var debug_menu_control: Control = DebugMenu.get_node_or_null(^"DebugMenu") as Control
	if debug_menu_control:
		debug_menu_control.theme = DEV_THEME
	else:
		Log.error("DebugMenu autoload has no DebugMenu Control, F3 menu shows dialogue font")


# typed like current value ∴ "2" on float field = 2.0. Strings raw ∵ str_to_var wants them quoted
func _parse_console_value_like(current: Variant, text: String) -> Variant:
	if typeof(current) in [TYPE_STRING, TYPE_STRING_NAME]:
		return text
	# str_to_var builds objects from Object(...)/Resource(...)
	for forbidden: String in ModManifest.FORBIDDEN_GENERAL_TEXT:
		if text.contains(forbidden):
			LimboConsole.error("value cant hold %s" % forbidden)
			return null
	var parsed: Variant = str_to_var(text)
	if parsed == null:
		LimboConsole.error("\"%s\" is no value, write it like 2.5, true, Vector2(1, 2)" % text)
		return null
	return type_convert(parsed, typeof(current))


func _save_tuned_profile_values() -> void:
	var tuning: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(ModLoader.USER_TUNING_FILE) and tuning.load(ModLoader.USER_TUNING_FILE) != OK:
		LimboConsole.error("%s is broken, not overwritten" % ModLoader.USER_TUNING_FILE)
		return
	for id: String in _tuned_profile_values:
		for field: String in _tuned_profile_values[id]:
			tuning.set_value("%s%s %s" % [ModManifest.PATCH_SECTION_PREFIX, ModLoader.PROFILE_KIND, id], field, _tuned_profile_values[id][field])
	if tuning.save(ModLoader.USER_TUNING_FILE) != OK:
		LimboConsole.error("could not write %s" % ModLoader.USER_TUNING_FILE)
		return
	LimboConsole.info("saved to %s" % ProjectSettings.globalize_path(ModLoader.USER_TUNING_FILE))


func _add_file_to_zip(zip: ZIPPacker, path: String, bytes: PackedByteArray) -> void:
	zip.start_file(path)
	zip.write_file(bytes)
	zip.close_file()


# looked up /command, cached one goes stale on respawn/level change
func _get_player_api() -> PlayerApi:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api:
		LimboConsole.error("no player in the scene")
	return api


#region Collision colors
## Purpose of shape for COLLISION_COLORS by area it belongs to,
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
		return &"sanity_drain" if (area as SanityArea).profile.extra_drain_per_second > 0.0 else &"sanctuary"
	var thing: InteractableThing = InteractableThing.get_interactable_from_zone(area)
	if thing:
		return &"dialogue" if thing.dialogue else &"interaction"
	return &""


func _on_node_added_color_collision_shape(node: Node) -> void:
	# deferred ∵ thing marks its zone in own _ready, after shape entered tree
	if node is CollisionShape3D:
		# id ∵ shape freed before deferred call fails converting typed argument
		_color_collision_shape.call_deferred(node.get_instance_id())


func _color_collision_shape(shape_id: int) -> void:
	var shape: CollisionShape3D = instance_from_id(shape_id) as CollisionShape3D
	if not shape:
		return
	var purpose: StringName = get_collision_purpose(shape)
	if purpose in COLLISION_COLORS:
		shape.debug_color = COLLISION_COLORS[purpose]
#endregion
