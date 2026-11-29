# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Opens [member text] in [ExplanationPanel] (HUD) when player walks in + writes it
## into journal as fact [code]journal.<persistent_id>[/code], panel shows journal too.
## Replaces [Label3D] explanation signs ∵ screen text reads better than text seen at angle.
## Needs [CollisionShape3D] child + mask on physics layer 2 ("player").
class_name ExplanationZone
extends Area3D

## Player entered, panel opens [member text].
signal player_entered(zone: ExplanationZone)
## Player left, panel stays open but click outside it no longer reopens it.
signal player_exited(zone: ExplanationZone)

## Every zone joins it on enter tree ∴ widgets find all of them in their _ready.
const GROUP: StringName = &"explanation_zones"
## Journal fact key = prefix + [member persistent_id].
const JOURNAL_FACT_PREFIX: String = "journal."
## Line in [member text] that starts new page.
const PAGE_BREAK: String = "---"

## Journal entry key, lowercase a-z, 0-9 + _. Unique within level is checked,
## within game is not: same id in 2 levels = 1 entry. Prefix w/ level, e.g. showcase_wall_jump.
## ⚠ Renaming it breaks saves that already hold it.
@export var persistent_id: String = ""
## First line = title, rest = pages split by line [constant PAGE_BREAK].
@export_multiline var text: String = ""


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	GameState.check_persistent_id_is_unique(self, persistent_id)
	if not RegEx.create_from_string("^[a-z0-9_]+$").search(persistent_id):
		Log.error("%s: persistent_id \"%s\" must be lowercase a-z, 0-9 + _, it is journal fact key" % [name, persistent_id])
	if text == "":
		Log.error("%s: no text, panel shows empty box" % name)
	# w/o shape/player layer player never enters + zone does ∅
	if not get_children().any(func(child: Node) -> bool: return child is CollisionShape3D or child is CollisionPolygon3D):
		Log.error("%s: no CollisionShape3D child, player never enters" % name)
	if collision_mask & SanityArea.PLAYER_LAYER == 0:
		Log.error("%s: collision_mask misses player layer 2, player never enters" % name)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Fact this zone writes its [member text] into.
func get_journal_fact_key() -> String:
	return JOURNAL_FACT_PREFIX + persistent_id


## First line of [param zone_text] w/o trailing ":", sign texts start w/ "WALL JUMP:" etc.
static func get_title(zone_text: String) -> String:
	return zone_text.get_slice("\n", 0).strip_edges().trim_suffix(":")


## Text after title, split at every line [constant PAGE_BREAK]. Always >= 1 page.
static func get_pages(zone_text: String) -> PackedStringArray:
	var body: String = zone_text.substr(zone_text.get_slice("\n", 0).length() + 1)
	var pages: PackedStringArray = PackedStringArray()
	for page: String in ("\n" + body + "\n").split("\n%s\n" % PAGE_BREAK):
		pages.append(page.strip_edges())
	return pages


## Fact key > text of every journal entry in [param facts], in order they were read.
static func find_journal_entries(facts: Dictionary[String, Variant]) -> Dictionary[String, String]:
	var entries: Dictionary[String, String] = {}
	for key: String in facts:
		if not key.begins_with(JOURNAL_FACT_PREFIX):
			continue
		if facts[key] is String:
			entries[key] = facts[key]
		else:
			Log.error("fact %s is %s, journal entry must be text" % [key, type_string(typeof(facts[key]))])
	return entries


func _on_body_entered(body: Node3D) -> void:
	if not (body.get(&"api") is PlayerApi):
		return
	# only on change ∵ set_fact writes save file every call
	if GameState.has_game_state() and GameState.get_fact(get_journal_fact_key(), "") != text:
		GameState.set_fact(get_journal_fact_key(), text)
	player_entered.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body.get(&"api") is PlayerApi:
		player_exited.emit(self)
