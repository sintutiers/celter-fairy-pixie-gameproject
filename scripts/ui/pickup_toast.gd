# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Shows "you picked up Bread", "no room for Bread"/"you used Bread" briefly > fades.
## Listens to [signal InventoryComponent.item_added], [signal InventoryComponent.add_failed]
## + [signal InventoryComponent.item_used]. Also "memories updated" on
## [signal ExplanationZone.journal_written].
## @experimental: Placeholder until there is inventory UI.
class_name PickupToast
extends Label

## Seconds until message has faded out.
@export var fade_time: float = 3.0

var _tween: Tween


func _ready() -> void:
	text = ""
	for zone: ExplanationZone in get_tree().get_nodes_in_group(ExplanationZone.GROUP):
		zone.journal_written.connect(_on_journal_written)
	# player made its api in _enter_tree, which runs before any _ready, see PlayerSpawner
	var api: PlayerApi = PlayerApi.find_local_player_api(get_tree())
	if not api or not api.inventory:
		Log.error("%s: no player with InventoryComponent in scene" % name)
		return
	api.inventory.item_added.connect(_on_item_added)
	api.inventory.add_failed.connect(_on_add_failed)
	api.inventory.item_used.connect(_on_item_used)


func _on_journal_written(zone: ExplanationZone) -> void:
	_show_toast_message("memories updated: %s" % Journal.get_title(Journal.get_written_text(zone.text)))


func _on_item_added(item: ItemData, count: int) -> void:
	var amount: String = " x%d" % count if count > 1 else ""
	_show_toast_message("you picked up %s%s" % [item.get_display_label(), amount])


func _on_add_failed(item: ItemData) -> void:
	_show_toast_message("no room for %s" % item.get_display_label())


func _on_item_used(item: ItemData, consumed: bool) -> void:
	var label: String = item.get_display_label()
	var destroyed: String = "\n%s has been destroyed" % label if consumed else ""
	_show_toast_message("you used %s%s" % [label, destroyed])


func _show_toast_message(message: String) -> void:
	text = message
	modulate.a = 1.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, fade_time)
