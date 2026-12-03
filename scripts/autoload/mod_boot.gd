# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## First autoload: loads mods before any other autoload/main menu loads content ∴ [code][asset][/code]
## swaps of mods reach menu music + theme too. [ModLoader] is static, this only starts it early
## + runs [method ModMain.started] once rest exists.
extends Node


func _init() -> void:
	ModLoader.load_mods()


func _ready() -> void:
	# deferred ∴ every autoload + main scene are added first
	_start_mods.call_deferred()


func _start_mods() -> void:
	ModLoader.start_mods()
