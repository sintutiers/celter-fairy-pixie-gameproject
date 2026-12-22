# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## First autoload ∴ mods load before anything else loads content + their asset swaps reach menu music + theme too.
extends Node


func _init() -> void:
	ModLoader.load_mods()


func _ready() -> void:
	# every autoload + main scene exist first
	_start_mods.call_deferred()


# first in = last out ∴ ∅ looks up content after it
func _exit_tree() -> void:
	ModLoader.forget_loaded_mods()


func _start_mods() -> void:
	ModLoader.start_mods()
