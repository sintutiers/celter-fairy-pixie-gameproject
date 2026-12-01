# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## GUT pre-run hook: cuts whole run off from player once, before any test ∴ no test can forget it
## + crashed run leaves ∅ behind. Set in [code].gutconfig.json[/code] (CI) + GUT panel Pre-Run Hook (editor).
## Save > [constant GameIsolatedTest.TEST_SAVE_PATH]. Options > in-memory [PlayerConfig] w/ defaults,
## only Maaack menus + start up write it to disk + ∅ of them runs in tests. Audio muted.
## Auto explanations off ∴ ∅ save never opens pausing popup in levels, paused tree stops GUT waits.
## Global RNG seeded ∴ randf/pick_random (fun value, whispers, lying prompt) give same values every run.
## Logic test that needs exact values gives that system own seeded RandomNumberGenerator, like [Journal].
## State charts only report to editor debugger when one listens, headless (CI) has none + errors on every message.
extends GutHookScript

const MASTER_BUS_INDEX: int = 0
const GLOBAL_RNG_SEED: int = 1


func run() -> void:
	GameState.save_path = GameIsolatedTest.TEST_SAVE_PATH
	PlayerConfig.config_file = ConfigFile.new()
	PlayerConfig.config_file.set_value(AppSettings.GAME_SECTION, GameSettings.AUTO_EXPLANATIONS_KEY, false)
	AudioServer.set_bus_mute(MASTER_BUS_INDEX, true)
	seed(GLOBAL_RNG_SEED)
	if not EngineDebugger.is_active():
		gut.get_tree().node_added.connect(_on_node_added_stop_state_chart_tracking)


# node_added fires before chart _ready, where it makes its debugger remote
func _on_node_added_stop_state_chart_tracking(node: Node) -> void:
	if node is StateChart:
		(node as StateChart).track_in_editor = false
