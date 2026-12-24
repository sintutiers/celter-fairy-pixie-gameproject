# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Pockets tab of [PlayerBook]: every carried item, what it is + button for ones that do something.
## @experimental: Placeholder until inventory UI is decided (FDD Inventory + Items).
class_name PocketsPage
extends ScrollContainer

## Button was pressed, item is not used yet.
signal item_picked(item: ItemData)

const EMPTY_TEXT: String = "nothing in here"

@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)


# book pauses game ∴ items cant change while its open
func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	for row: Node in _rows.get_children():
		row.queue_free()
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api or not api.inventory:
		Log.error("%s: no player w/ InventoryComponent, pockets stay empty" % name)
		return
	if api.inventory.items.is_empty():
		_add_label(_rows, EMPTY_TEXT, &"DialogueHint")
	for item: ItemData in api.inventory.items:
		_add_item_row(item, api.inventory.items[item])


func _add_item_row(item: ItemData, count: int) -> void:
	var header: HBoxContainer = HBoxContainer.new()
	_rows.add_child(header)
	_add_label(header, item.get_display_label() + (" x%d" % count if count > 1 else ""), &"DialogueTitle")
	if item.is_usable():
		var button: Button = Button.new()
		button.text = "use"
		button.accessibility_name = "use %s" % item.get_display_label()
		button.theme_type_variation = &"DialogueButton"
		button.pressed.connect(item_picked.emit.bind(item))
		header.add_child(button)
	if item.description != "":
		_add_label(_rows, item.description, &"DialogueHint")


func _add_label(parent: Container, text: String, theme_type: StringName) -> void:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = theme_type
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
