# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base for tests that read/write save: every test starts w/ ∅ save file + ∅ state in memory,
## [method GameState.start_game] gives it game state. Save path + options are cut off once /run by
## pre_run_hook.gd, run w/o it errors + still uses test save ∴ real save is never touched.
## Subclass overriding a hook calls [code]super()[/code] first.
class_name GameIsolatedTest
extends GutTest

## Own save file, deleted before each test + after last one.
const TEST_SAVE_PATH: String = "user://test_save.json"


#region Setup/Teardown
func before_all() -> void:
	# GUT cant abort run from here + quit waits for frame end ∴ save is redirected anyway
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
# also files GameState writes beside save: tmp while writing, backup on import, broken on bad JSON
func _delete_test_save_files() -> void:
	for suffix: String in ["", ".tmp", ".backup", ".broken"]:
		var path: String = TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			fail_test("could not delete %s, next test may see it" % path)
#endregion
