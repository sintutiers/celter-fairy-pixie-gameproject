# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Signals of [GameState] ∵ static class cant have own signals. Only instance is
## [member GameState.events], lives as long as game ∴ connections survive new game + import.
class_name GameStateEvents
extends RefCounted

## Emitted after [method GameState.set_fact] saved [param value] under [param key]. Every fact
## write passes there: dialogue + [PlayerApi] (opinion, favor, debt, quest), journal, console.
signal fact_changed(key: String, value: Variant)
