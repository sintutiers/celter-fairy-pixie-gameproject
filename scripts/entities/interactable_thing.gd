# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
@icon("res://scripts/entities/table2 duke.png")
## Anything player can interact w/: tree, box, person. Reach = interaction_zone.
## Missing requires_flag, missing requires_item/no room for item = blocked: ∅ is given + thing stays.
class_name InteractableThing
extends Node3D

## reason = REQUIRES_ITEM/REQUIRES_FLAG/FULL.
signal blocked(actor: PlayerApi, reason: StringName)
## Not emitted when blocked. For siblings that react (NPC stops walking).
signal started(actor: PlayerApi)
## Before free_after frees node.
signal finished(actor: PlayerApi)

## Physics layer 5 ("interaction"), only for zones + player sensor.
const ZONE_LAYER: int = 1 << 4
const _ZONE_OWNER_META: StringName = &"interactable_thing"
const REQUIRES_ITEM: StringName = &"requires_item"
const REQUIRES_FLAG: StringName = &"requires_flag"
const FULL: StringName = &"full"

@export var enabled: bool = true
## Sprite is paused otherwise.
@export var animate_on_interact: bool = false
@export var free_after: bool = false
## Until interaction ended. Off = player keeps moving (signs, barks).
@export var locks_player: bool = true
## W/ free_after: once freed it stays gone. Must be unique within level.
@export var persistent_id: String = ""
## For animate_on_interact, ∅ = single [AnimatedSprite3D] below this node.
@export var sprite: AnimatedSprite3D
## Only shape matters, layer + mask are set from code. ∅ = direct [Area3D] child,
## w/o one sphere is built from interact_radius (auto_radius for auto).
@export var interaction_zone: Area3D
## Metres, only used when sphere is built.
@export var interact_radius: float = 2.0
@export_group("Pickup")
## All/∅: w/ no room it blocks w/ FULL.
@export var item: ItemData
@export var item_count: int = 1
## It is not taken away.
@export var requires_item: ItemData
## See [method PlayerApi.set_level_flag]. Checked before requires_item.
@export var requires_flag: String = ""
## Only visible while requires_flag is set, e.g. light that says come here. ∅ = none.
@export var shown_while_open: Node3D
## Other way around, e.g. roots that hold it shut. ∅ = none.
@export var hidden_while_open: Node3D
## Runs when player walks into zone, not on interact press. W/ dialogue = cutscene, see [Stage]:
## locks_player counts, once /save = free_after + persistent_id. W/o dialogue it never locks.
## Entering while disabled/during other interaction does not count, walk out + back in.
@export var auto: bool = false
## Metres, only used when sphere is built.
@export var auto_radius: float = 1.0
@export_group("Dialogue")
## Gets actor as extra game state.
@export var dialogue: DialogueResource
@export var dialogue_cue: String = "start"
## Shown when blocked, ignored for auto. ∅ = silent.
@export var blocked_cue: String = ""
@export_group("Finish")
## Global fact set when interaction ended, before finished. ∅ = none.
## Level reacts to fact, not to this node ∴ thing can be placeholder/replaced by mod.
@export var finished_fact: String = ""
## ∅ = true.
@export var finished_fact_value: String = ""
## Entry link written when interaction ended, see [method PlayerApi.add_journal_entry]. ∅ = none.
@export var journal_entry: String = ""

var _is_running: bool = false


## Null for any other area.
static func get_interactable_from_zone(zone: Area3D) -> InteractableThing:
	# get_meta logs error when key is missing, even w/ null default
	return zone.get_meta(_ZONE_OWNER_META) if zone.has_meta(_ZONE_OWNER_META) else null


func _ready() -> void:
	GameState.check_persistent_id(self, persistent_id)
	if persistent_id != "" and not free_after:
		Log.warn("%s: persistent_id does nothing without free_after" % name)
	_check_dialogue_cues()
	_update_open_look()
	GameState.events.level_flag_changed.connect(_on_level_flag_changed)
	# taken in earlier visit
	if free_after and persistent_id != "" and GameState.get_placed_level_flag(self, get_finished_flag_key()):
		queue_free()
		return
	_setup_interaction_zone()
	if not animate_on_interact:
		return
	if not sprite:
		sprite = Component.find_descendant_of_type(self, AnimatedSprite3D, true) as AnimatedSprite3D
	if sprite:
		sprite.pause()


## Returns when interaction ended ∴ caller can hold interact lock for all of it.
func execute_interaction_for_actor(actor: PlayerApi) -> void:
	if not enabled or _is_running:
		return
	if requires_flag != "" and not actor.get_level_flag(requires_flag):
		await _block_interaction_for_actor(actor, REQUIRES_FLAG)
		return
	if requires_item and not actor.has_item(requires_item.get_item_id()):
		await _block_interaction_for_actor(actor, REQUIRES_ITEM)
		return
	if item and not actor.add_item(item.get_item_id(), item_count):
		await _block_interaction_for_actor(actor, FULL)
		return
	# not after dialogue: item is already saved in inventory ∴ quitting mid dialogue would leave both pickup + item
	if free_after and persistent_id != "":
		GameState.set_placed_level_flag(self, get_finished_flag_key())
	_is_running = true
	GameLog.write(&"interact", "started", str(name))
	started.emit(actor)
	if animate_on_interact and sprite:
		sprite.play()
	if dialogue:
		DialogueManager.show_dialogue_balloon(dialogue, dialogue_cue, [actor])
		await DialogueManager.dialogue_ended
	_is_running = false
	GameLog.write(&"interact", "finished", str(name))
	if finished_fact != "":
		var value: Variant = true
		if finished_fact_value != "":
			value = finished_fact_value
		actor.set_fact(finished_fact, value)
	if journal_entry != "":
		actor.add_journal_entry(journal_entry)
	finished.emit(actor)
	if free_after:
		queue_free()


## What thing itself looks like, shown_while_open is not part of it.
func get_visuals() -> Array[GeometryInstance3D]:
	var visuals: Array[GeometryInstance3D] = []
	for geometry: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if not shown_while_open or (geometry != shown_while_open and not shown_while_open.is_ancestor_of(geometry)):
			visuals.append(geometry)
	return visuals


# wrong cue only fails on interact ∴ checked on load
func _check_dialogue_cues() -> void:
	if not dialogue:
		return
	var cues: PackedStringArray = dialogue.get_cues()
	for cue: String in [dialogue_cue, blocked_cue]:
		if cue != "" and cue not in cues:
			Log.error("%s: cue \"%s\" not in %s" % [name, cue, dialogue.resource_path])


# player sensor monitors, not zone
func _setup_interaction_zone() -> void:
	if not interaction_zone:
		var child_zones: Array[Node] = find_children("*", "Area3D", false, false)
		interaction_zone = child_zones.front() if not child_zones.is_empty() else null
	if not interaction_zone:
		interaction_zone = _build_default_interaction_zone()
	interaction_zone.collision_layer = ZONE_LAYER
	interaction_zone.collision_mask = 0
	interaction_zone.monitoring = false
	interaction_zone.monitorable = true
	interaction_zone.set_meta(_ZONE_OWNER_META, self)


func _build_default_interaction_zone() -> Area3D:
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = auto_radius if auto else interact_radius
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var zone: Area3D = Area3D.new()
	zone.name = "InteractionZone"
	zone.add_child(collision)
	add_child(zone)
	return zone


func _on_level_flag_changed(_level_path: String, flag: String, _value: bool) -> void:
	if flag == requires_flag:
		_update_open_look()


func _update_open_look() -> void:
	var is_open: bool = requires_flag == "" or GameState.get_placed_level_flag(self, requires_flag)
	if shown_while_open:
		shown_while_open.visible = is_open
	if hidden_while_open:
		hidden_while_open.visible = not is_open


func _block_interaction_for_actor(actor: PlayerApi, reason: StringName) -> void:
	GameLog.write(&"interact", "blocked", str(name), str(reason))
	blocked.emit(actor, reason)
	if auto or not dialogue or blocked_cue == "":
		return
	_is_running = true
	DialogueManager.show_dialogue_balloon(dialogue, blocked_cue, [actor])
	await DialogueManager.dialogue_ended
	_is_running = false


func get_finished_flag_key() -> String:
	return SaveKeys.THING_FINISHED_FLAG_PREFIX + persistent_id
