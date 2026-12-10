# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## TDD conventions grep can check, on every .gd w/ SPDX header outside [constant ContentChecks.EXCLUDED_DIRECTORIES].
## Writing voice (no em dash/apostrophe) also on DOC_FILES + .dialogue files.
## Maaack template scripts have no header ∴ they are left alone.
## Judgment rules (abstraction, naming quality, comment tone) stay review work, regex gets them wrong.
extends GutTest

const SPDX_HEADER: String = "# SPDX-FileCopyrightText:"
## Only these read [Input], rest gets [InputFrame] through [InputComponent] ∴ replays + tests drive it.
const INPUT_READING_SCRIPTS: Array[String] = ["res://scripts/components/player_input_component.gd"]
## Only these touch [Input] for output (gamepad rumble, mouse capture), never to read it.
const INPUT_OUTPUT_SCRIPTS: Array[String] = [
	"res://scripts/components/threat_feedback_component.gd",
	"res://scripts/autoload/debug_commands.gd",
]
## Sounds on this bus (music) may overlap, see test_same_sound_never_overlaps.
const MUSIC_BUS: String = "Music"
## Docs w/ same writing voice as code comments. Design docs (GDD/FDD/TDD) are not checked.
const DOC_FILES: Array[String] = ["res://README.md"]
## Core + general mods live here, engine core may not point into it.
const MODS_DIR: String = "res://mods/"

# path > source of every script w/ SPDX header, read once
var _sources: Dictionary[String, String] = {}


#region Setup/Teardown
func before_all() -> void:
	for path: String in ContentChecks.find_files("res://", "gd"):
		var source: String = FileAccess.get_file_as_string(path)
		if source.begins_with(SPDX_HEADER):
			_sources[path] = _blank_string_blocks(source)
#endregion


#region Tests
func test_scripts_folder_has_spdx_headers() -> void:
	var violations: PackedStringArray = PackedStringArray()
	for path: String in ContentChecks.find_files("res://scripts", "gd"):
		if path not in _sources:
			violations.append(path)
	_assert_no_violations(violations, "script w/o SPDX header (Adding New Stuff)")


func test_one_class_per_file_named_after_it() -> void:
	var class_name_pattern: RegEx = RegEx.create_from_string("(?m)^class_name (\\w+)")
	var inner_class_pattern: RegEx = RegEx.create_from_string("(?m)^class \\w+")
	var violations: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		var found: RegExMatch = class_name_pattern.search(_sources[path])
		# PlayerBody2D = player_body_2d.gd ∴ compared w/o case + underscores
		if found and found.get_string(1).to_lower() != path.get_file().get_basename().replace("_", "").to_lower():
			violations.append("%s: class_name %s" % [path, found.get_string(1)])
		if inner_class_pattern.search(_sources[path]):
			violations.append("%s: inner class" % path)
	_assert_no_violations(violations, "one class per file, file named after class (rule 10)")


func test_components_get_dependencies_from_body() -> void:
	var violations: PackedStringArray = _find_code_lines(
		RegEx.create_from_string("get_parent\\(|get_node\\(\\s*\"\\.\\.|\\$\"?\\.\\."),
		func(path: String) -> bool: return path.begins_with("res://scripts/components/"),
	)
	_assert_no_violations(violations, "component looks up own dependency, body wires it (Component Wiring)")


func test_only_input_components_read_input() -> void:
	var violations: PackedStringArray = _find_code_lines(
		RegEx.create_from_string("\\bInput\\."),
		func(path: String) -> bool: return path not in INPUT_READING_SCRIPTS and path not in INPUT_OUTPUT_SCRIPTS,
	)
	_assert_no_violations(violations, "reads Input directly, use InputComponent.get_frame() (ANTIPATTERNS)")


func test_shared_names_are_constants() -> void:
	var violations: PackedStringArray = _find_code_lines(
		RegEx.create_from_string("\\b(play|send_event|travel)\\(\\s*&?\""),
		func(_path: String) -> bool: return true,
	)
	_assert_no_violations(violations, "typed-out name, use Animations/StateEvents constant (rule 10)")


# members only need ## when name + types + tags dont give contract, regex cant judge that
func test_classes_have_doc_comment() -> void:
	var member_pattern: RegEx = RegEx.create_from_string("^class_name ")
	# annotations + their # why comments that may sit between doc comment + class_name
	var annotation_pattern: RegEx = RegEx.create_from_string("^(@(icon|tool|abstract)\\b|# )")
	var violations: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		# test names are the docs
		if path.begins_with("res://scripts/test/"):
			continue
		var lines: PackedStringArray = _sources[path].split("\n")
		for index: int in lines.size():
			if not member_pattern.search(lines[index]):
				continue
			var above: int = index - 1
			while above >= 0 and annotation_pattern.search(lines[above]):
				above -= 1
			if above < 0 or not lines[above].begins_with("##"):
				violations.append("%s:%d: %s" % [path, index + 1, lines[index]])
	_assert_no_violations(violations, "class_name w/o ## doc comment above it (API DOCS)")


# project only warns (Maaack template scripts are untyped) ∴ rule 14 is enforced here for our code
func test_everything_is_typed() -> void:
	var violations: PackedStringArray = _find_code_lines(
		# var x = / var x := , for x in , func x(): w/o return type
		RegEx.create_from_string("^\\s*(static\\s+)?(var|const)\\s+\\w+\\s*:?=|^\\s*for\\s+\\w+\\s+in\\b|func\\s*\\w*\\([^)]*\\)\\s*:"),
		func(_path: String) -> bool: return true,
	)
	violations.append_array(_find_untyped_parameters())
	_assert_no_violations(violations, "declaration w/o type (rule 14)")


func test_private_members_stay_in_own_class() -> void:
	var private_access_pattern: RegEx = RegEx.create_from_string("\\b([A-Za-z_]\\w*)\\._[a-z]\\w*")
	var class_name_pattern: RegEx = RegEx.create_from_string("(?m)^class_name (\\w+)")
	var violations: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		var own_class: RegExMatch = class_name_pattern.search(_sources[path])
		var allowed: Array[String] = ["self", "super", own_class.get_string(1) if own_class else "self"]
		var lines: PackedStringArray = _sources[path].split("\n")
		for index: int in lines.size():
			if lines[index].strip_edges().begins_with("#"):
				continue
			for found: RegExMatch in private_access_pattern.search_all(lines[index]):
				if found.get_string(1) not in allowed:
					violations.append("%s:%d: %s" % [path, index + 1, lines[index].strip_edges()])
	_assert_no_violations(violations, "_private member used outside its class (FUNCTION NAMING)")


# unknown channel only errors once that line runs
func test_game_log_channels_exist() -> void:
	var channel_pattern: RegEx = RegEx.create_from_string("GameLog\\.write\\(\\s*&\"(\\w+)\"")
	var violations: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		for found: RegExMatch in channel_pattern.search_all(_sources[path]):
			if StringName(found.get_string(1)) not in GameLog.channels:
				violations.append("%s: %s" % [path, found.get_string(1)])
	_assert_no_violations(violations, "GameLog channel not in GameLog.channels (Debug)")


func test_components_extend_component() -> void:
	var component_script: Script = Component
	var violations: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		if not path.begins_with("res://scripts/components/") or path == component_script.resource_path:
			continue
		var base: Script = load(path) as Script
		while base and base != component_script:
			base = base.get_base_script()
		if not base:
			violations.append(path)
	_assert_no_violations(violations, "script in scripts/components/ does not extend Component (Components)")


# writing voice: dont/isnt + no em dash (AI tell). Comments + strings count, both are read
func test_no_em_dashes_or_apostrophes() -> void:
	# letter + apostrophe + letter = contraction/possessive, quoting like '%s' passes
	var pattern: RegEx = RegEx.create_from_string("\u2014|\u2019|[A-Za-z]'[A-Za-z]")
	# markdown link target is file name, cant be renamed from here
	var link_target_pattern: RegEx = RegEx.create_from_string("\\(<[^>]*>\\)")
	var texts: Dictionary[String, String] = _sources.duplicate()
	for path: String in DOC_FILES:
		assert_true(FileAccess.file_exists(path), "%s missing, update DOC_FILES" % path)
		texts[path] = FileAccess.get_file_as_string(path)
	for path: String in ContentChecks.find_files("res://", "dialogue"):
		texts[path] = FileAccess.get_file_as_string(path)
	var violations: PackedStringArray = PackedStringArray()
	for path: String in texts:
		var lines: PackedStringArray = texts[path].split("\n")
		for index: int in lines.size():
			if pattern.search(link_target_pattern.sub(lines[index], "", true)):
				violations.append("%s:%d: %s" % [path, index + 1, lines[index].strip_edges()])
	_assert_no_violations(violations, "em dash or apostrophe, write dont/isnt (writing voice)")


# fix warning instead of hiding it
func test_no_warning_ignore() -> void:
	var violations: PackedStringArray = _find_code_lines(
		RegEx.create_from_string("^\\s*@warning_ignore"),
		func(_path: String) -> bool: return true,
	)
	_assert_no_violations(violations, "@warning_ignore hides warning, fix it instead")


# same file twice at once restarts it: SoundManager.stop_sound right before play_sound, or 1 player
# /sound w/ max_polyphony 1, play() again cuts old sound (Godot docs AudioStreamPlayer.max_polyphony).
# Music + Maaack UI sounds left out
func test_same_sound_never_overlaps() -> void:
	var violations: PackedStringArray = _find_unstopped_sound_manager_plays()
	violations.append_array(_find_code_lines(
		RegEx.create_from_string("max_polyphony\\s*=\\s*(?!1\\b)"),
		# test folder skipped: regex in this file matches itself
		func(path: String) -> bool: return not path.begins_with("res://scripts/test/"),
	))
	violations.append_array(_find_overlapping_scene_players())
	_assert_no_violations(violations, "same audio file can play twice at once, stop_sound it first/1 player w/ max_polyphony 1")


# rule above leans on this default
func test_audio_players_restart_by_default() -> void:
	for player: Node in [AudioStreamPlayer.new(), AudioStreamPlayer2D.new(), AudioStreamPlayer3D.new()]:
		assert_eq(player.get(&"max_polyphony"), 1, "%s plays overlapping by default" % player.get_class())
		player.free()


# Maaack owns music (blending between scenes), UI sounds + bus volumes (options menu saves them)
# ∴ SoundManager only plays game sound effects, else 2 tracks play/volume fights options
func test_sound_manager_only_plays_sound_effects() -> void:
	var violations: PackedStringArray = _find_code_lines(
		RegEx.create_from_string("SoundManager\\.(play_music\\w*|stop_music|pause_music|resume_music|play_ui_sound\\w*|stop_ui_sound|set_\\w*volume)\\("),
		func(_path: String) -> bool: return true,
	)
	_assert_no_violations(violations, "SoundManager music/UI sound/volume call, Maaack does those")


# member init runs before node is in tree, _ready adds child ∴ scene never in tree leaves it orphaned
func test_child_nodes_made_in_ready() -> void:
	var member_new_pattern: RegEx = RegEx.create_from_string("^(static\\s+)?var\\s+\\w+\\s*:\\s*\\w+\\s*=\\s*(\\w+)\\.new\\(")
	var violations: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		var lines: PackedStringArray = _sources[path].split("\n")
		for index: int in lines.size():
			var found: RegExMatch = member_new_pattern.search(lines[index])
			if found and _is_node_type(found.get_string(2)):
				violations.append("%s:%d: %s" % [path, index + 1, lines[index]])
	_assert_no_violations(violations, "node made on member init, make it in _ready")


# mods can be disabled/replaced ∴ code outside them reaches them only through ModLoader content ids.
# loader finds mods ∴ may name folder, tests skipped ∵ they may load fixture mods
func test_engine_core_never_points_at_mods() -> void:
	var allowed_folders: Array[String] = [MODS_DIR, "res://scripts/mods/", "res://scripts/test/"]
	var violations: PackedStringArray = _find_code_lines(
		RegEx.create_from_string(MODS_DIR),
		func(path: String) -> bool: return not allowed_folders.any(func(folder: String) -> bool: return path.begins_with(folder)),
	)
	_assert_no_violations(violations, "mod path outside mods, use ModApi capability/id")


# profile saved inside scene ("New XProfile" in inspector) = own copy ∴ mod patches + tuning file miss it
func test_scenes_never_embed_profiles() -> void:
	var profile_scripts: PackedStringArray = _find_profile_script_paths()
	var ext_pattern: RegEx = RegEx.create_from_string("^\\[ext_resource .*path=\"([^\"]+)\" id=\"([^\"]+)\"")
	var script_pattern: RegEx = RegEx.create_from_string("^script = ExtResource\\(\"([^\"]+)\"\\)")
	var violations: PackedStringArray = PackedStringArray()
	for path: String in ContentChecks.find_files("res://", "tscn"):
		var ext_paths: Dictionary[String, String] = {}
		var is_in_sub_resource: bool = false
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in lines.size():
			if lines[index].begins_with("["):
				is_in_sub_resource = lines[index].begins_with("[sub_resource")
				var ext: RegExMatch = ext_pattern.search(lines[index])
				if ext:
					ext_paths[ext.get_string(2)] = ext.get_string(1)
				continue
			var script: RegExMatch = script_pattern.search(lines[index])
			if is_in_sub_resource and script and ext_paths.get(script.get_string(1), "") in profile_scripts:
				violations.append("%s:%d" % [path, index + 1])
	_assert_no_violations(violations, "profile saved inside scene, use a profiles/ .tres or leave it ∅ (default id)")
#endregion


#region Helpers
# SoundManager pool hands each call own player ∴ play_sound w/o stop_sound of same stream on line above overlaps
func _find_unstopped_sound_manager_plays() -> PackedStringArray:
	var play_pattern: RegEx = RegEx.create_from_string("SoundManager\\.play_sound\\(\\s*([^,)]+)")
	var found_lines: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		var lines: PackedStringArray = _sources[path].split("\n")
		for index: int in lines.size():
			var play: RegExMatch = play_pattern.search(lines[index])
			if not play or lines[index].strip_edges().begins_with("#"):
				continue
			var stop_call: String = "SoundManager.stop_sound(%s)" % play.get_string(1).strip_edges()
			if index == 0 or stop_call not in lines[index - 1]:
				found_lines.append("%s:%d: %s" % [path, index + 1, lines[index].strip_edges()])
	return found_lines


# "path: node" for audio players in own scenes that overlap: max_polyphony > 1 or
# 2 players w/ same stream in 1 scene, music bus left out
func _find_overlapping_scene_players() -> PackedStringArray:
	var player_pattern: RegEx = RegEx.create_from_string("^\\[node name=\"([^\"]+)\" type=\"AudioStreamPlayer(2D|3D)?\"")
	var stream_pattern: RegEx = RegEx.create_from_string("(?m)^stream = (\\w+\\(\"[^\"]+\"\\))")
	var polyphony_pattern: RegEx = RegEx.create_from_string("(?m)^max_polyphony = (\\d+)")
	var music_pattern: RegEx = RegEx.create_from_string("(?m)^bus = &\"%s\"" % MUSIC_BUS)
	var found: PackedStringArray = PackedStringArray()
	for path: String in ContentChecks.find_files("res://", "tscn"):
		# stream > node names playing it
		var players: Dictionary[String, Array] = {}
		for block: String in FileAccess.get_file_as_string(path).split("\n["):
			var player: RegExMatch = player_pattern.search("[" + block)
			if not player or music_pattern.search(block):
				continue
			var polyphony: RegExMatch = polyphony_pattern.search(block)
			if polyphony and polyphony.get_string(1).to_int() > 1:
				found.append("%s: %s max_polyphony %s" % [path, player.get_string(1), polyphony.get_string(1)])
			var stream: RegExMatch = stream_pattern.search(block)
			if stream:
				if not players.has(stream.get_string(1)):
					players[stream.get_string(1)] = []
				players[stream.get_string(1)].append(player.get_string(1))
		for stream: String in players:
			if players[stream].size() > 1:
				found.append("%s: %s share %s" % [path, ", ".join(PackedStringArray(players[stream])), stream])
	return found


# """ blocks hold other languages (js for web export) ∴ blanked, line numbers stay
func _blank_string_blocks(source: String) -> String:
	var parts: PackedStringArray = source.split('"""')
	for index: int in range(1, parts.size(), 2):
		parts[index] = "\n".repeat(parts[index].count("\n"))
	return '"""'.join(parts)


# "path:line: code" for every non comment line matching pattern in scripts is_checked accepts
func _find_code_lines(pattern: RegEx, is_checked: Callable) -> PackedStringArray:
	var found_lines: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		if not is_checked.call(path):
			continue
		var lines: PackedStringArray = _sources[path].split("\n")
		for index: int in lines.size():
			if not lines[index].strip_edges().begins_with("#") and pattern.search(lines[index]):
				found_lines.append("%s:%d: %s" % [path, index + 1, lines[index].strip_edges()])
	return found_lines


# "path:line: code" for every parameter w/o type, also in signatures over several lines
func _find_untyped_parameters() -> PackedStringArray:
	var signature_start_pattern: RegEx = RegEx.create_from_string("\\bfunc\\s*\\w*\\(")
	var found_lines: PackedStringArray = PackedStringArray()
	for path: String in _sources:
		var lines: PackedStringArray = _sources[path].split("\n")
		var index: int = 0
		while index < lines.size():
			var start: RegExMatch = signature_start_pattern.search(lines[index])
			if not start or lines[index].strip_edges().begins_with("#"):
				index += 1
				continue
			var signature_line: int = index
			var parameters: String = _read_parameters(lines, index, start.get_end())
			for parameter: String in _split_top_level(parameters):
				# name: Type = default, only part before = matters
				if parameter.strip_edges() != "" and ":" not in parameter.get_slice("=", 0):
					found_lines.append("%s:%d: %s" % [path, signature_line + 1, parameter.strip_edges()])
			index += 1
	return found_lines


# text between "(" at column + its matching ")", may span lines
func _read_parameters(lines: PackedStringArray, line_index: int, column: int) -> String:
	var depth: int = 1
	var parameters: String = ""
	var text: String = lines[line_index].substr(column)
	while true:
		for character: String in text:
			if character == "(":
				depth += 1
			elif character == ")":
				depth -= 1
				if depth == 0:
					return parameters
			parameters += character
		line_index += 1
		if line_index >= lines.size():
			return parameters
		parameters += " "
		text = lines[line_index]
	return parameters


# commas inside default values (Vector2(1, 2)) are not parameter breaks
func _split_top_level(parameters: String) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	var depth: int = 0
	var current: String = ""
	for character: String in parameters:
		if character in "([{":
			depth += 1
		elif character in ")]}":
			depth -= 1
		if character == "," and depth == 0:
			parts.append(current)
			current = ""
		else:
			current += character
	parts.append(current)
	return parts


# engine class or class_name script whose base chain reaches Node
func _is_node_type(type_name: String) -> bool:
	if ClassDB.class_exists(type_name):
		return ClassDB.is_parent_class(type_name, &"Node")
	for global_class: Dictionary in ProjectSettings.get_global_class_list():
		if global_class["class"] == type_name:
			return _is_node_type(global_class["base"])
	return false


# script paths of every global class that extends Profile
func _find_profile_script_paths() -> PackedStringArray:
	var base_by_class: Dictionary[String, String] = {}
	var path_by_class: Dictionary[String, String] = {}
	for info: Dictionary in ProjectSettings.get_global_class_list():
		base_by_class[str(info["class"])] = str(info["base"])
		path_by_class[str(info["class"])] = str(info["path"])
	var paths: PackedStringArray = PackedStringArray()
	for global_class: String in base_by_class:
		var current: String = global_class
		while current != "Profile" and base_by_class.has(current):
			current = base_by_class[current]
		if current == "Profile":
			paths.append(path_by_class[global_class])
	return paths


func _assert_no_violations(violations: PackedStringArray, rule: String) -> void:
	assert_eq(violations.size(), 0, "%s:\n%s" % [rule, "\n".join(violations)])
#endregion
