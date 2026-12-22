# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Cuts whole GUT run off from player once ∴ no test can forget it. Set in [code].gutconfig.json[/code] (CI) + GUT panel Pre-Run Hook (editor).
## Test save, in-memory [PlayerConfig], muted audio, seeded global RNG.
## Auto explanations off ∵ pausing popup in levels stops GUT waits.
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
