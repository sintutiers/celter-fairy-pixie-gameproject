# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Mods of player: zips read by [GeneralMods] (data vs code, own folder only) + [ModManifest]
## checks that keep their mod.cfg from running code or posing as core mod.
extends GutTest

const ZIPS_DIR: String = "res://scripts/test/fixtures/mod_zips/"
const MINIMAL_CFG: String = "[mod]\nnamespace=\"%s\"\nid=\"y\"\nversion=\"1.0.0\"\n"


func test_zip_w_only_raw_files_is_data_mod() -> void:
	var manifest: ModManifest = GeneralMods.read_zip_mod(ZIPS_DIR + "data_mod.zip")
	assert_true(manifest.is_data)
	assert_true(manifest.is_general)
	assert_eq(manifest.folder, "res://mods/someone/zipped_data/")
	assert_eq(manifest.get_config_default("brightness"), 0.5)


func test_zip_w_script_is_code_mod() -> void:
	assert_false(GeneralMods.read_zip_mod(ZIPS_DIR + "code_mod.zip").is_data)


func test_godot_export_zip_is_code_mod_w_content_list() -> void:
	var manifest: ModManifest = GeneralMods.read_zip_mod(ZIPS_DIR + "godot_export_mod.zip")
	assert_not_null(manifest, ".godot/imported + .godot/exported + project files are allowed")
	assert_false(manifest.is_data)
	assert_has(manifest.zip_files, "items/lantern.tres.remap", "content listed from zip, not DirAccess")


func test_zip_w_file_outside_own_folder_is_refused() -> void:
	assert_null(GeneralMods.read_zip_mod(ZIPS_DIR + "outside_file.zip"))
	assert_push_error("every file must be in")


func test_player_cfg_that_builds_objects_is_refused() -> void:
	var cfg_text: String = MINIMAL_CFG % "x" + "[patch item base:bread]\nuse_dialogue=Resource(\"res://evil.gd\")\n"
	assert_null(ModManifest.load_from_text(cfg_text, "user://mods/x/y", true))
	assert_push_error("it can run code")


func test_engine_must_be_major_minor() -> void:
	assert_null(ModManifest.load_from_text(MINIMAL_CFG % "x" + "engine=\"4\"\n", "user://mods/x/y", true))
	assert_push_error("must be <major>.<minor>")


func test_player_mod_cant_be_core() -> void:
	assert_null(ModManifest.load_from_text(MINIMAL_CFG % ModManifest.CORE_NAMESPACE, "res://mods/core/y", true))
	assert_push_error("only for mods inside the game")


func test_thunderstore_manifest_from_mod_cfg() -> void:
	var manifest: ModManifest = ModManifest.load_from_folder("res://scripts/test/fixtures/mods/test/patcher")
	var thunderstore: Dictionary = manifest.to_thunderstore_manifest()
	assert_eq(thunderstore["name"], "patcher")
	assert_eq(thunderstore["version_number"], "1.0.0")
	assert_eq(Array(thunderstore["dependencies"]), ["core-base-0.1.0"])


func test_mod_set_brings_back_saved_choices() -> void:
	var manifest: ModManifest = GeneralMods.read_zip_mod(ZIPS_DIR + "data_mod.zip")
	# players real choices put back after ∵ ENABLED_FILE is shared w/ game
	var players_choices: String = FileAccess.get_file_as_string(GeneralMods.ENABLED_FILE)
	GeneralMods.set_enabled(manifest, true)
	assert_true(GeneralMods.save_mod_set("gut_test_set"))
	GeneralMods.set_enabled(manifest, false)
	assert_true(GeneralMods.load_mod_set("gut_test_set"))
	assert_true(GeneralMods.is_enabled(manifest))
	assert_has(GeneralMods.get_mod_sets(), "gut_test_set")
	DirAccess.remove_absolute(GeneralMods.MOD_SETS_DIR + "gut_test_set.cfg")
	if players_choices.is_empty():
		DirAccess.remove_absolute(GeneralMods.ENABLED_FILE)
	else:
		FileAccess.open(GeneralMods.ENABLED_FILE, FileAccess.WRITE).store_string(players_choices)


func test_mod_set_name_must_be_file_name() -> void:
	assert_false(GeneralMods.save_mod_set("a/b"))
	assert_push_error("cant be a file name")
