# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Hidden value answer (GDD cut list "fun value", FDD hidden meter): rolls [constant FUN_FACT]
## 1 to 100 once per save, dialogue checks ranges for rare lines. Player never sees number.
## @experimental: Prototype for FDD questions, see showcase 19_Npc.
class_name FunValue
extends Node

## Fact w/ rolled value, ∅ fact = not rolled yet.
const FUN_FACT: String = "fun_value.roll"


func _ready() -> void:
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api:
		Log.error("%s: needs player in scene" % name)
		return
	if api.get_fact(FUN_FACT, null) == null:
		api.set_fact(FUN_FACT, randi_range(1, 100))
