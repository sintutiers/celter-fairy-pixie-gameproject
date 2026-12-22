# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Project name that twitches sideways, turns red + swaps some letters > snaps back.
## Root must be plain Control, Container would undo twitch.
class_name FlickerTitle
extends Control

# no symbols ∴ it looks misread instead of hacked
const CORRUPT_CHARACTERS: String = "abcdefghijklmnopqrstuvwxyz"

## Seconds between flickers.
@export var min_wait: float = 3.0
## Seconds between flickers.
@export var max_wait: float = 8.0
## Sideways, in pixels.
@export var max_offset: float = 6.0
## Chance /letter.
@export_range(0.0, 1.0) var corrupt_chance: float = 0.15
@export var flicker_color: Color = Color(0.9, 0.3, 0.4)

var _tween: Tween

@onready var _label: Label = $Label


func _ready() -> void:
	_queue_next_title_flicker()


func _queue_next_title_flicker() -> void:
	_tween = create_tween()
	_tween.tween_interval(randf_range(min_wait, max_wait))
	_tween.tween_callback(_flicker_title)


func _flicker_title() -> void:
	# read at each flicker ∵ config name label sets it later
	var clean_text: String = _label.text
	var rest_position: Vector2 = _label.position
	_tween = create_tween()
	for i: int in randi_range(2, 4):
		_tween.tween_callback(_show_corrupted_title.bind(clean_text, rest_position))
		_tween.tween_interval(randf_range(0.03, 0.08))
	_tween.tween_callback(_restore_clean_title.bind(clean_text, rest_position))
	_tween.tween_callback(_queue_next_title_flicker)


func _show_corrupted_title(clean_text: String, rest_position: Vector2) -> void:
	_label.position = rest_position + Vector2(randf_range(-max_offset, max_offset), 0.0)
	_label.modulate = flicker_color
	_label.text = _get_corrupted_text(clean_text)


func _restore_clean_title(clean_text: String, rest_position: Vector2) -> void:
	_label.position = rest_position
	_label.modulate = Color.WHITE
	_label.text = clean_text


func _get_corrupted_text(clean_text: String) -> String:
	var corrupted: String = ""
	for character: String in clean_text:
		if character != " " and randf() < corrupt_chance:
			corrupted += CORRUPT_CHARACTERS[randi_range(0, CORRUPT_CHARACTERS.length() - 1)]
		else:
			corrupted += character
	return corrupted
