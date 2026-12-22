# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base for tests that read/write save: every test starts w/ ∅ save file + ∅ state in memory.
## Subclass overriding hook calls [code]super()[/code] first.
class_name GameIsolatedTest
extends GutTest

const TEST_SAVE_PATH: String = "user://test_save.json"


#region Setup/Teardown
func before_all() -> void:
	# pre_run_hook.gd didnt run. GUT cant abort from here ∴ save is redirected anyway
	if GameState.save_path != TEST_SAVE_PATH:
		Log.error("GUT ran w/o pre_run_hook.gd, options are not isolated. Set Pre-Run Hook in GUT panel")
		GameState.save_path = TEST_SAVE_PATH


func before_each() -> void:
	_delete_test_save_files()
	GameState.unload()


func after_all() -> void:
	_delete_test_save_files()
	GameState.unload()
#endregion


#region Helpers
## 3D player w/ sanity + inventory in tree, found by [method PlayerApi.find_local_player_api].
## Own profiles ∵ base ones are shared w/ every other test.
func add_test_player() -> PlayerBody:
	var player: PlayerBody = PlayerBody.new()
	var sanity: SanityComponent = SanityComponent.new()
	sanity.value = sanity.max_sanity
	player.add_child(sanity)
	var inventory: InventoryComponent = InventoryComponent.new()
	inventory.profile = InventoryProfile.new()
	player.add_child(inventory)
	add_child_autofree(player)
	return player


# also files GameState writes beside save
func _delete_test_save_files() -> void:
	for suffix: String in ["", ".tmp", ".backup", ".broken"]:
		var path: String = TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			fail_test("could not delete %s, next test may see it" % path)
#endregion
