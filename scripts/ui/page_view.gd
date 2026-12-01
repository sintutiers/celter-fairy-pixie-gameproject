# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Title + markdown page + footer (< page count >) of [ExplanationPanel] + [JournalBook] ∴ both look + read same.
## Owner turns pages: calls show_page + sets button text/state, buttons only emit pressed.
class_name PageView
extends VBoxContainer

## On = text grows box (popup). Off = text fills space + scrolls (journal tab).
@export var fits_text: bool = false

@onready var title_label: Label = %Title
@onready var text_label: MarkdownLabel = %Text
@onready var page_label: Label = %Page
@onready var previous_button: Button = %Previous
@onready var next_button: Button = %Next


func _ready() -> void:
	text_label.fit_content = fits_text
	text_label.scroll_active = not fits_text


## Shows page_text as page page_index (from 0) of page_count.
func show_page(page_text: String, page_index: int, page_count: int) -> void:
	text_label.markdown_text = page_text
	page_label.text = "%d / %d" % [page_index + 1, page_count]
