extends "res://addons/gd-plug/plug.gd"


func _plugging() -> void:
	plug("antzGames/Antz-Debug-Menu", {"tag": "v1.3.0", "on_updated": "_reapply_debug_menu_web_fix"})
	plug("nathanhoad/godot_dialogue_manager", {"branch": "main"})
	plug("GDQuest/GDScript-formatter", {"branch": "main", "include": ["addons/GDQuest_GDScript_formatter/"]})
	plug("derkork/godot-statecharts", {
		"tag": "v0.22.5",
		"include": ["addons/godot_state_charts/"],
		"exclude": ["addons/godot_state_charts/csharp/"],
	})
	plug("bitwes/Gut", {"tag": "v9.7.1"})
	plug("limbonaut/limbo_console", {
		"tag": "v0.8.0",
		"install_root": "addons/limbo_console",
		"include": ["."],
		"exclude": [".git/", ".github/", ".gitignore", ".gitattributes"],
	})
	plug("russmatney/log.gd", {"tag": "v0.3.1", "include": ["addons/log/", "addons/reload_current_scene/"]})
	# Maaack/Godot-Game-Template (+ plugin_updater) updates through its own Plugin Updater, not here
	plug("daenvil/MarkdownLabel", {"tag": "v1.4.0"})
	plug("ramokz/phantom-camera", {"tag": "v0.11.0.4"})
	plug("Fifut/project-time-tracker", {"tag": "v3.0.1"})
	plug("Maran23/script-ide", {"branch": "master"})
	plug("nathanhoad/godot_sound_manager", {"branch": "main"})
	# git tree has ∅ linux/windows/web binaries + keeps addon under bin/ ∴ only LICENSE from git,
	# addon itself comes from release zip of same tag, see _install_godot_sandbox_release
	plug("libriscv/godot-sandbox", {
		"tag": "v0.60",
		"install_root": "addons/godot_sandbox",
		"include": ["LICENSE"],
		"on_updated": "_install_godot_sandbox_release",
	})
	# addon sits in godot-client/addons/SpacetimeDB/ + gd-plug keeps repo paths ∴ only LICENSE through gd-plug,
	# addon itself copied by _install_spacetimedb_addon. 0.2 = default branch, ∅ main
	plug("flametime/Godot-SpacetimeDB-SDK", {
		"branch": "0.2",
		"install_root": "addons/SpacetimeDB",
		"include": ["LICENSE"],
		"on_updated": "_install_spacetimedb_addon",
	})


# install copies upstream debug_menu.gd over web fix 9273b90 ∴ patch it again after every install
func _reapply_debug_menu_web_fix(_plugin: Dictionary) -> void:
	if not OS.get_environment(ENV_TEST).is_empty():
		return
	var project_path := ProjectSettings.globalize_path("res://")
	var output := []
	var exit_code := OS.execute("git", ["-C", project_path, "apply", project_path.path_join("patches/debug_menu_web_fix.patch")], output, true)
	if exit_code != OK:
		logger.error("debug_menu web fix patch failed, upstream changed? %s" % output)


# release zip = addons/godot_sandbox/ w/ binaries of every platform. Double precision ones skipped ∵ game is single precision.
# Files written here are not in gd-plug index ∴ uninstall leaves them, delete addons/godot_sandbox/ by hand
func _install_godot_sandbox_release(plugin: Dictionary) -> void:
	if not OS.get_environment(ENV_TEST).is_empty():
		return
	var zip_path := ProjectSettings.globalize_path(DEFAULT_PLUG_DIR.path_join("godot-sandbox-%s.zip" % plugin["tag"]))
	var url := "https://github.com/libriscv/godot-sandbox/releases/download/%s/godot-sandbox.zip" % plugin["tag"]
	var output := []
	if OS.execute("curl", ["-sSfL", "-o", zip_path, url], output, true) != OK:
		logger.error("godot-sandbox release download failed: %s" % output)
		return
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		logger.error("godot-sandbox release zip %s does not open" % zip_path)
		return
	for file in zip.get_files():
		if not file.begins_with("addons/godot_sandbox/") or file.ends_with("/") or ".double." in file:
			continue
		DirAccess.make_dir_recursive_absolute(("res://" + file).get_base_dir())
		var target := FileAccess.open("res://" + file, FileAccess.WRITE)
		if not target:
			logger.error("could not write res://%s" % file)
			continue
		target.store_buffer(zip.read_file(file))
	zip.close()
	# v0.60 downloader.gd doesnt parse (untyped := ), fixed on upstream main ∴ drop patch once release has it
	var project_path := ProjectSettings.globalize_path("res://")
	output.clear()
	if OS.execute("git", ["-C", project_path, "apply", project_path.path_join("patches/godot_sandbox_downloader_type.patch")], output, true) != OK:
		logger.error("godot-sandbox downloader patch failed, upstream changed? %s" % output)


# Files written here are not in gd-plug index ∴ uninstall leaves them + files upstream deleted stay, delete addons/SpacetimeDB/ by hand
func _install_spacetimedb_addon(plugin: Dictionary) -> void:
	if not OS.get_environment(ENV_TEST).is_empty():
		return
	var source: String = (plugin["plug_dir"] as String).path_join("godot-client/addons/SpacetimeDB")
	if directory_copy_recursively(source, "res://addons/SpacetimeDB", {"include": ["godot-client/addons/SpacetimeDB/"]}).is_empty():
		logger.error("SpacetimeDB addon not found in %s, upstream moved it?" % source)
