# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [ModLoader] registers mod content by namespaced id, applies [code][patch][/code] sections (scene ones /instance),
## runs [ModMain] phases + checks requires/replaces. Fixture mods load once /session ∴ tests load only when missing.
extends GutTest

const FIXTURE_MODS_DIR: String = "res://scripts/test/fixtures/mods/test/"


func test_bare_id_means_base_game() -> void:
	assert_eq(ModLoader.get_full_content_id("bread"), "base:bread")
	assert_eq(ModLoader.get_full_content_id("other:bread"), "other:bread")
	assert_eq(ItemData.load_item_by_id("bread"), ItemData.load_item_by_id("base:bread"))
	assert_eq(ItemData.load_item_by_id("bread").get_item_id(), "base:bread")


func test_mod_content_is_registered_and_patched() -> void:
	_load_fixture_once("patcher", ItemData.CONTENT_KIND, "patcher:stone")
	var stone: ItemData = ItemData.load_item_by_id("patcher:stone")
	assert_eq(stone.display_name, "Patched stone")
	assert_eq(stone.sanity_restore, 40.0, "int in cfg patches float field")
	var lamp: Node = autofree((load(ModLoader.get_content_path(ModLoader.SCENE_KIND, "patcher:lamp")) as PackedScene).instantiate())
	ModLoader.apply_scene_patches("patcher:lamp", lamp)
	assert_eq((lamp.get_node("Light") as OmniLight3D).light_energy, 3.0, "node path patch on scene instance")


func test_asset_file_must_be_in_mod_folder() -> void:
	_load_fixture_once("patcher", ItemData.CONTENT_KIND, "patcher:stone")
	assert_false(ModLoader.patch_content("patcher", ModLoader.SCENE_KIND, "patcher:lamp/Light", { "light_projector": "../../icon.png" }))
	assert_push_error("must be a path inside mod folder")


func test_mod_cfg_adds_item_and_level_spawn() -> void:
	_load_fixture_once("adder", ItemData.CONTENT_KIND, "adder:rotten_bread")
	var rotten: ItemData = ItemData.load_item_by_id("adder:rotten_bread")
	assert_eq(rotten.display_name, "Rotten bread")
	assert_eq(rotten.sanity_restore, -5.0)
	assert_eq(rotten.description, ItemData.load_item_by_id("bread").description, "rest from base:bread")
	assert_eq(rotten.get_item_id(), "adder:rotten_bread")
	var level: Node = autofree(Node.new())
	level.scene_file_path = ModLoader.get_content_path(ModLoader.LEVEL_KIND, "base:showcase")
	ModLoader.spawn_level_additions(level)
	var candle: Node3D = level.get_node_or_null("ExtraCandle") as Node3D
	assert_not_null(candle, "spawned in level root")
	if candle:
		assert_eq(candle.position, Vector3(1, 0, 2))


func test_sandboxed_mod_patches_through_game_api() -> void:
	if not ClassDB.class_exists(&"SgdModLoader"):
		pending("godot-sandbox addon not installed")
		return
	_load_fixture_once("sandboxed", ItemData.CONTENT_KIND, "sandboxed:sand")
	assert_eq(ItemData.load_item_by_id("sandboxed:sand").display_name, "Patched in sandbox")


func test_patch_only_sets_saved_fields() -> void:
	assert_false(ModLoader.patch_content("test", ItemData.CONTENT_KIND, "bread", { "resource_path": "res://x.tres" }))
	assert_push_error("only those can be patched")


func test_mod_script_phases_patch_and_swap() -> void:
	_load_fixture_once("scripted", ItemData.CONTENT_KIND, "scripted:pebble")
	var pebble: ItemData = ItemData.load_item_by_id("scripted:pebble")
	assert_eq(pebble.display_name, "Scripted pebble")
	assert_eq(pebble.description, "final ran", "final phase runs after patch phase")
	assert_eq(ModLoader.get_active_scene_id("scripted:old_lamp"), "scripted:new_lamp")
	var lamp: Node = autofree(ModLoader.instantiate_scene("scripted:old_lamp"))
	assert_eq(lamp.name, &"NewLamp", "replaced scene spawns")
	assert_true(lamp.get("is_glowing"), "node script swapped")


func test_base_provides_player() -> void:
	assert_eq(ModLoader.get_capability_provider("player"), "base")


func test_replaced_mod_is_skipped() -> void:
	if ModLoader.get_content_path(ItemData.CONTENT_KIND, "replacer_b:b_thing") == "":
		ModLoader.load_mod_folders(PackedStringArray([FIXTURE_MODS_DIR + "replaced_a", FIXTURE_MODS_DIR + "replacer_b"]))
	assert_eq(ModLoader.get_content_path(ItemData.CONTENT_KIND, "replaced_a:a_thing"), "")
	assert_ne(ModLoader.get_content_path(ItemData.CONTENT_KIND, "replacer_b:b_thing"), "")
	assert_eq(
		ModLoader.get_content_path(ModLoader.SCENE_KIND, "replaced_a:thing"),
		FIXTURE_MODS_DIR + "replacer_b/entities/thing.tscn",
		"replacer answers to ids of replaced mod",
	)


func test_scene_of_unloaded_mod_has_id_but_no_path() -> void:
	var path: String = ModLoader.MODS_DIR + "someone/gone/entities/thing.tscn"
	assert_eq(ModLoader.get_content_id(path), "gone:thing")
	assert_eq(ModLoader.get_content_path(ModLoader.SCENE_KIND, "gone:thing"), "", "resolver skips spawning it")


func test_mod_missing_capability_is_skipped() -> void:
	assert_false(ModLoader.load_mod_folders(PackedStringArray([FIXTURE_MODS_DIR + "needs_missing"])))
	assert_push_error("provides")


func test_mod_depending_on_skipped_mod_is_skipped() -> void:
	assert_false(ModLoader.load_mod_folders(PackedStringArray([FIXTURE_MODS_DIR + "needs_missing", FIXTURE_MODS_DIR + "needs_dropped"])))
	assert_push_error("provides")
	assert_push_error("missing/circular dependency")
	assert_null(ModLoader.get_manifest("needs_dropped"))


func test_mod_in_wrong_folder_is_skipped() -> void:
	assert_false(ModLoader.load_mod_folders(PackedStringArray([FIXTURE_MODS_DIR + "wrong_folder"])))
	assert_push_error("folder must be <namespace>/<id>/")


func test_mod_loaded_after_game_log_writes_log() -> void:
	var channel: StringName = ModLoader.get_log_channel("late")
	ModApi.new("late").write_log("hello")
	assert_true(GameLog.channels.has(channel), "channel added on first write")
	GameLog.channels.erase(channel)


func _load_fixture_once(folder: String, kind: StringName, content_id: String) -> void:
	if ModLoader.get_content_path(kind, content_id) == "":
		assert_true(ModLoader.load_mod_folders(PackedStringArray([FIXTURE_MODS_DIR + folder])))
