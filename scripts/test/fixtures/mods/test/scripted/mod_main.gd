# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Fixture for test_mod_loader: patches + swaps own content, final overwrites patch.
extends ModMain


func patch(api: ModApi) -> void:
	api.patch(&"item", "scripted:pebble", { "display_name": "Scripted pebble", "description": "patch ran" })
	api.replace_scene("scripted:old_lamp", "scripted:new_lamp")
	api.replace_node_script("scripted:new_lamp", ".", load(ModLoader.get_mod_folder(api.mod_id) + "glowing_lamp.gd"))


# runs after every patch phase ∴ its description wins
func final(api: ModApi) -> void:
	api.patch(&"item", "scripted:pebble", { "description": "final ran" })
