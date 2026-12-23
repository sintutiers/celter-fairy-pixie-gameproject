# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Signals of [GameState] ∵ static class cant have own ones, see [member GameState.events].
## Lives as long as game ∴ connections survive new game + import.
class_name GameStateEvents
extends RefCounted

## Emitted after value is saved, for every fact write.
signal fact_changed(key: String, value: Variant)
## Emitted after flag is saved, for every flag write in any level.
signal level_flag_changed(level_path: String, flag: String, value: bool)
## See [method PlayerApi.look_in_mirror].
signal mirror_requested
