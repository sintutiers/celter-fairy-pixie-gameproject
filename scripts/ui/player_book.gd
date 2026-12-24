# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Book player carries: memories, pockets, journal + mirror tabs. Opens on last tab/newest memory. Pauses game while open.
## Mirror + real journal tab are hidden until [constant SaveKeys.MIRROR_FACT]/[constant SaveKeys.REAL_JOURNAL_FACT] is set.
class_name PlayerBook
extends PopupWindowPanel

## Close it again, see game_menu_controller.gd for opening.
const CLOSE_ACTIONS: Array[StringName] = [&"book", &"journal"]

@onready var _tabs: TabContainer = %Tabs
# tab title = node name
@onready var _journal: JournalBook = %Memories
@onready var _pockets: PocketsPage = %Pockets
@onready var _real_journal: JournalBook = %Journal
@onready var _mirror: MirrorPage = %Mirror


func _ready() -> void:
	super()
	_update_found_tabs()
	# book stays in tree while game runs ∴ checked on every open
	visibility_changed.connect(_update_found_tabs)
	GameState.events.fact_changed.connect(_on_fact_changed)
	_pockets.item_picked.connect(_on_item_picked)


# _input ∵ GUI would use tab key to move focus
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for action: StringName in CLOSE_ACTIONS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			close()
			return


## Index when fact_key is ""/not read yet. Doesnt open book.
func show_journal(fact_key: String) -> void:
	_tabs.current_tab = _tabs.get_tab_idx_from_control(_journal)
	_journal.open_entry(fact_key)


## Doesnt open book.
func show_mirror() -> void:
	_tabs.current_tab = _tabs.get_tab_idx_from_control(_mirror)


# entry facts are only set once, see PickupToast
func _on_fact_changed(key: String, _value: Variant) -> void:
	if key.begins_with(SaveKeys.JOURNAL_FACT_PREFIX) and not Journal.is_page(key):
		show_journal(key)


# closed first ∵ dialogue of item needs running game
func _on_item_picked(item: ItemData) -> void:
	await close()
	# press on button would click through balloon too
	await get_tree().process_frame
	var interaction: InteractionComponent = Component.find_local_player_component(get_tree(), InteractionComponent) as InteractionComponent
	if item.use_dialogue and interaction:
		interaction.lock_until_dialogue_ended()
	PlayerApi.find_local_player_api(get_tree()).use_item(item.get_item_id())


func _update_found_tabs() -> void:
	_tabs.set_tab_hidden(_tabs.get_tab_idx_from_control(_mirror), not GameState.get_fact(SaveKeys.MIRROR_FACT))
	_tabs.set_tab_hidden(_tabs.get_tab_idx_from_control(_real_journal), not GameState.get_fact(SaveKeys.REAL_JOURNAL_FACT))
