# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base of optional mod_main.gd, override only phases mod needs. Every mod finishes phase
## before next starts: register (add content/hooks) > patch (change other content) > final (last fixes + checks).
## ⚠ Those 3 run in [code]ModBoot._init[/code]: ∅ scene tree, ∅ other autoloads yet.
## started = once those + first scene exist. Never run in editor.
class_name ModMain
extends RefCounted


func register(_api: ModApi) -> void:
	pass


func patch(_api: ModApi) -> void:
	pass


func final(_api: ModApi) -> void:
	pass


func started(_api: ModApi) -> void:
	pass
