# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## [PocketsPage] lists carried items, only usable ones have button.
extends GameIsolatedTest

const PAGE_SCENE: PackedScene = preload("res://scenes/windows/pockets_page.tscn")

var _page: PocketsPage
var _api: PlayerApi


#region Setup/Teardown
func before_each() -> void:
	super()
	GameState.start_game()
	_api = add_test_player().api
	_page = PAGE_SCENE.instantiate() as PocketsPage
	_page.hide()
	add_child_autofree(_page)
#endregion


#region Tests
func test_only_usable_items_have_button() -> void:
	_api.add_item("bread", 2)
	_api.add_item("iron_nail")
	_page.show()
	var buttons: Array[Node] = _page.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 1, "bread, not nail")
	watch_signals(_page)
	(buttons[0] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(_page.item_picked, [ItemData.load_item_by_id("bread")])


func test_empty_pockets_say_so() -> void:
	_page.show()
	var labels: Array[Node] = _page.find_children("*", "Label", true, false)
	assert_eq(labels.size(), 1)
	assert_eq((labels[0] as Label).text, PocketsPage.EMPTY_TEXT)
#endregion
