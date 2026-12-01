extends "res://addons/gd-plug/plug.gd"


func _plugging() -> void:
	plug("antzGames/Antz-Debug-Menu", {"tag": "v1.3.0", "on_updated": "_reapply_debug_menu_web_fix"})
	plug("nathanhoad/godot_dialogue_manager", {"tag": "v4.2.0"})
	plug("GDQuest/GDScript-formatter", {"tag": "0.27.0", "include": ["addons/GDQuest_GDScript_formatter/"]})
	plug("derkork/godot-statecharts", {
		"tag": "v0.22.5",
		"include": ["addons/godot_state_charts/"],
		"exclude": ["addons/godot_state_charts/csharp/"],
	})
	plug("bitwes/Gut", {"tag": "v9.7.1"})
	plug("cluttered-code/godot-health-hitbox-hurtbox", {"tag": "v5.0.4", "include": ["addons/health_hitbox_hurtbox/"]})
	plug("limbonaut/limbo_console", {
		"tag": "v0.8.0",
		"install_root": "addons/limbo_console",
		"include": ["."],
		"exclude": [".git/", ".github/", ".gitignore", ".gitattributes"],
	})
	plug("russmatney/log.gd", {"tag": "v0.3.0", "include": ["addons/log/", "addons/reload_current_scene/"]})
	plug("Maaack/Godot-Game-Template", {
		"tag": "v1.8.0",
		"include": [
			"addons/maaacks_game_template/",
			"addons/clean_copy_examples/",
			"addons/maaacks_music_controller/",
			"addons/maaacks_scene_loader/",
			"addons/maaacks_ui_sound_controller/",
			"addons/plugin_updater/",
		],
		"exclude": ["addons/maaacks_game_template/examples/", "addons/maaacks_scene_loader/examples/"],
	})
	plug("daenvil/MarkdownLabel", {"tag": "v1.4.0"})
	plug("ramokz/phantom-camera", {"tag": "v0.11.0.4"})
	plug("Fifut/project-time-tracker", {"tag": "v3.0.1"})
	plug("Maran23/script-ide", {"tag": "2.2.5"})
	# main 4 commits past v2.6.2, no newer tag
	plug("nathanhoad/godot_sound_manager", {"commit": "1c041582db806a0d0edad77111d1fb7a009346ef"})
	# not managed: addon is in godot-client/addons/SpacetimeDB + gd-plug keeps repo paths ∴ would land in res://godot-client/
	# flametime/Godot-SpacetimeDB-SDK v0.3.3


# install copies upstream debug_menu.gd over web fix 9273b90 ∴ patch it again after every install
func _reapply_debug_menu_web_fix(_plugin: Dictionary) -> void:
	if not OS.get_environment(ENV_TEST).is_empty():
		return
	var project_path := ProjectSettings.globalize_path("res://")
	var output := []
	var exit_code := OS.execute("git", ["-C", project_path, "apply", project_path.path_join("patches/debug_menu_web_fix.patch")], output, true)
	if exit_code != OK:
		logger.error("debug_menu web fix patch failed, upstream changed? %s" % output)
