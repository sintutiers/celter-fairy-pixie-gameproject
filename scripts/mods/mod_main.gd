# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base of a mods optional mod_main.gd. [ModLoader] calls register > patch > final on every
## loaded mod, all mods finish a phase before next starts ∴ patch sees content of every mod +
## final sees every patch. Override only phases mod needs. Not run in editor.
## register = add content/hooks, patch = change other content, final = last fixes + checks.
## ⚠ Those 3 run in [code]ModBoot._init[/code]: ∅ scene tree, ∅ other autoloads yet.
## started = once every autoload + first scene exist ∴ nodes, get_tree + autoloads go there.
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
