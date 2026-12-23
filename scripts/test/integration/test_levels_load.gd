# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Loads every level game lists + runs it for RUN_FRAMES. GUT fails test on any push_error ∴ load checks of broken scene fail CI.
## 2D levels (2D player = prototype) are skipped.
extends GameIsolatedTest

const GAME_SCENE_PATH: String = "res://scenes/game/game.tscn"
const PLAYER_2D_SCENE_PATH: String = "res://scenes/game/player_2d.tscn"
# deferred _on_setup runs + spawned player drops onto floor in these
const RUN_FRAMES: int = 30

var _level_paths: Array[String] = _read_level_paths()


#region Tests
func test_level_runs_without_errors(level_path: String = use_parameters(_level_paths)) -> void:
	var level_scene: PackedScene = load(level_path) as PackedScene
	assert_not_null(level_scene, "%s loads as scene" % level_path)
	if not level_scene:
		return
	var level: Node = level_scene.instantiate()
	# its balloon would outlive level + run into next test
	if level.get("intro"):
		(level.get("intro") as InteractableThing).enabled = false
	add_child_autofree(level)
	await wait_physics_frames(RUN_FRAMES)
	assert_not_null(PlayerApi.find_local_player_api(get_tree()), "%s has player" % level_path)


# flags have no list ∴ set somewhere = in .dialogue/by used pickup/entered sanctuary of same level
func test_required_flags_are_set_somewhere(level_path: String = use_parameters(_level_paths)) -> void:
	var level_scene: PackedScene = load(level_path) as PackedScene
	assert_not_null(level_scene, "%s loads as scene" % level_path)
	if not level_scene:
		return
	# not in tree ∴ ∅ runs
	var level: Node = autofree(level_scene.instantiate())
	var nodes: Array[Node] = level.find_children("*", "", true, false)
	var set_flags: PackedStringArray = _find_flags_set_in_dialogue()
	for node: Node in nodes:
		if node is InteractableThing and (node as InteractableThing).persistent_id != "":
			set_flags.append((node as InteractableThing).get_finished_flag_key())
		elif node is SanityArea and (node as SanityArea).persistent_id != "":
			set_flags.append((node as SanityArea).get_entered_flag_key())
	var never_set: PackedStringArray = PackedStringArray()
	for node: Node in nodes:
		var thing: InteractableThing = node as InteractableThing
		if thing and thing.requires_flag != "" and thing.requires_flag not in set_flags:
			never_set.append("%s: %s" % [level.get_path_to(thing), thing.requires_flag])
	assert_eq(never_set.size(), 0, "requires_flag nothing sets, thing stays locked:\n%s" % "\n".join(never_set))


# typo in win_fact/end_facts/regrow_fact = level never reacts, ∅ error
func test_listened_facts_are_set_somewhere(level_path: String = use_parameters(_level_paths)) -> void:
	var level_scene: PackedScene = load(level_path) as PackedScene
	assert_not_null(level_scene, "%s loads as scene" % level_path)
	if not level_scene:
		return
	# not in tree ∴ ∅ runs. resolved ∵ things are placeholders, their facts live in entity scenes
	var level: Node = autofree(level_scene.instantiate())
	PlaceholderResolver.resolve_placeholders(level)
	var nodes: Array[Node] = level.find_children("*", "", true, false)
	var set_facts: PackedStringArray = _find_facts_set_in_dialogue()
	var listened: Dictionary[String, String] = {}
	for node: Node in nodes:
		if node is InteractableThing and (node as InteractableThing).finished_fact != "":
			set_facts.append((node as InteractableThing).finished_fact)
		elif node is ShrinkingSanctuary:
			listened[(node as ShrinkingSanctuary).regrow_fact] = "%s regrow_fact" % level.get_path_to(node)
	if "win_fact" in level:
		listened[level.get("win_fact")] = "win_fact"
		var end_facts: Dictionary = level.get("end_facts")
		for fact: String in end_facts:
			listened[fact] = "end_facts key"
			listened[end_facts[fact]] = "end_facts blocking fact"
	var never_set: PackedStringArray = PackedStringArray()
	for fact: String in listened:
		if fact != "" and fact not in set_facts:
			never_set.append("%s: %s" % [listened[fact], fact])
	assert_eq(never_set.size(), 0, "%s listens for facts nothing sets:\n%s" % [level_path, "\n".join(never_set)])


# only errors once scene gets there. cue itself only, not cues it jumps to
func test_stage_directions_name_nodes_in_level(level_path: String = use_parameters(_level_paths)) -> void:
	var level_scene: PackedScene = load(level_path) as PackedScene
	assert_not_null(level_scene, "%s loads as scene" % level_path)
	if not level_scene:
		return
	# not in tree ∴ ∅ runs
	var level: Node = autofree(level_scene.instantiate())
	PlaceholderResolver.resolve_placeholders(level)
	var wrong: PackedStringArray = PackedStringArray()
	for node: Node in level.find_children("*", "", true, false):
		var thing: InteractableThing = node as InteractableThing
		if not thing or not thing.dialogue:
			continue
		for node_name: String in _find_stage_names_in_cue(thing.dialogue.resource_path, thing.dialogue_cue):
			var count: int = level.find_children(node_name, "Node3D", true, false).size()
			if count != 1:
				wrong.append("%s ~ %s: %d nodes named %s" % [level.get_path_to(thing), thing.dialogue_cue, count, node_name])
	assert_eq(wrong.size(), 0, "stage direction needs exactly 1 node w/ that name:\n%s" % "\n".join(wrong))
#endregion


#region Helpers
func _find_stage_names_in_cue(dialogue_path: String, cue: String) -> PackedStringArray:
	# show_title takes text, not node name
	var direction_pattern: RegEx = RegEx.create_from_string("\\bstage\\.(?!show_title)\\w+\\(([^)]*)\\)")
	var string_pattern: RegEx = RegEx.create_from_string("\"([^\"]*)\"")
	var names: PackedStringArray = PackedStringArray()
	var is_in_cue: bool = false
	for line: String in FileAccess.get_file_as_string(dialogue_path).split("\n"):
		if line.begins_with("~ "):
			is_in_cue = line.trim_prefix("~ ").strip_edges() == cue
		var direction: RegExMatch = direction_pattern.search(line) if is_in_cue else null
		if not direction:
			continue
		for found: RegExMatch in string_pattern.search_all(direction.get_string(1)):
			names.append(found.get_string(1))
	return names


# list LevelManager + console level use, read w/o running game.tscn
func _read_level_paths() -> Array[String]:
	var level_paths: Array[String] = []
	var game_scene_state: SceneState = (load(GAME_SCENE_PATH) as PackedScene).get_state()
	for node_index: int in game_scene_state.get_node_count():
		if game_scene_state.get_node_name(node_index) != &"SceneLister":
			continue
		for property_index: int in game_scene_state.get_node_property_count(node_index):
			if game_scene_state.get_node_property_name(node_index, property_index) == &"files":
				var files: Array = game_scene_state.get_node_property_value(node_index, property_index)
				level_paths.assign(files.filter(func(path: String) -> bool: return not _is_2d_level(path)))
	if level_paths.is_empty():
		Log.error("no SceneLister files in %s, no level is tested" % GAME_SCENE_PATH)
	return level_paths


# "uid::type::path"
func _is_2d_level(level_path: String) -> bool:
	for dependency: String in ResourceLoader.get_dependencies(level_path):
		if dependency.ends_with(PLAYER_2D_SCENE_PATH):
			return true
	return false


func _find_facts_set_in_dialogue() -> PackedStringArray:
	var set_fact_pattern: RegEx = RegEx.create_from_string("\\bset_fact\\(\\s*\"([^\"]*)\"")
	var facts: PackedStringArray = PackedStringArray()
	for path: String in ContentChecks.find_files("res://", "dialogue"):
		for found: RegExMatch in set_fact_pattern.search_all(FileAccess.get_file_as_string(path)):
			facts.append(found.get_string(1))
	return facts


func _find_flags_set_in_dialogue() -> PackedStringArray:
	var set_level_flag_pattern: RegEx = RegEx.create_from_string("\\bset_level_flag\\(\\s*\"([^\"]*)\"")
	var flags: PackedStringArray = PackedStringArray()
	for path: String in ContentChecks.find_files("res://", "dialogue"):
		for found: RegExMatch in set_level_flag_pattern.search_all(FileAccess.get_file_as_string(path)):
			flags.append(found.get_string(1))
	return flags
#endregion
