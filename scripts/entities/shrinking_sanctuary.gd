# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Hub sanctuary (GDD hub structure C): shrinks /task done + dies after last ∴ safe zone
## gets smaller as player does more themselves. Dying tree = only scripted way safe becomes unsafe.
## regrow = hub upgrade (GDD: upgrade your hub world?), wins back room of 1 task.
## Death counts tasks, not room ∴ last task kills it even after regrow.
## W/ task_quest_id done tasks come from quest stage + regrows from fact ∴ size
## survives reload. Showcase tree uses it, see tree.dialogue.
## Needs [CylinderShape3D] in first [CollisionShape3D] child.
class_name ShrinkingSanctuary
extends SanityArea

## Emitted when last task shrank it to ∅ + it stopped being safe. Also on load when already dead.
signal died

const SHRINK_PROFILE_ID: String = "base:shrinking_sanctuary"
## Numbers, shared by everything w/ same profile. ∅ = SHRINK_PROFILE_ID.
@export var shrink_profile: ShrinkingSanctuaryProfile:
	get:
		if not shrink_profile:
			shrink_profile = Profile.load_by_id(SHRINK_PROFILE_ID)
		return shrink_profile
## Floor disc that shrinks w/ it.
@export var disc: CSGCylinder3D
## Quest whose stage counts done tasks, e.g. feed_tree. ∅ = not saved, full again on reload.
@export var task_quest_id: String = ""
## Quest stage while 0 tasks are done, 1 task done = this + 1.
@export var task_quest_first_stage: int = 1
## Each set of this fact regrows, e.g. [member InteractableThing.finished_fact] of offering. ∅ = only regrow().
@export var regrow_fact: String = ""

var _shape: CylinderShape3D
var _start_radius: float
var _tasks_done: int = 0
# room won back by regrow, never more than tasks done
var _regrown: int = 0
# killed by next shrink/regrow ∴ 2 tweens never fight over radius
var _radius_tween: Tween


func _ready() -> void:
	super._ready()
	var collision: CollisionShape3D = Component.find_descendant_of_type(self, CollisionShape3D) as CollisionShape3D
	if not collision or not (collision.shape is CylinderShape3D) or not disc:
		Log.error("%s: needs CollisionShape3D w/ CylinderShape3D + disc" % name)
		return
	# own copy: radius changes at runtime + scene shape resource is shared by every instance
	_shape = collision.shape.duplicate() as CylinderShape3D
	collision.shape = _shape
	_start_radius = _shape.radius
	if task_quest_id != "":
		_load_saved_tasks()
	GameState.events.fact_changed.connect(_on_fact_changed)


## Shrinks by 1 task, dies at tasks. Also runs when task_quest_id advances.
func complete_task() -> void:
	if not _shape:
		Log.error("%s: complete_task() ignored, not set up (see error on load)" % name)
		return
	if _tasks_done >= shrink_profile.tasks:
		return
	_tasks_done += 1
	var tween: Tween = _tween_to_task_radius()
	if _tasks_done < shrink_profile.tasks:
		return
	await tween.finished
	_kill_sanctuary()


## Wins back room of 1 done task. ∅ before first task + after death ∵ death is scripted end.
## Also runs on regrow_fact.
func regrow() -> void:
	if not _shape:
		Log.error("%s: regrow() ignored, not set up (see error on load)" % name)
		return
	if _tasks_done - _regrown <= 0 or _tasks_done >= shrink_profile.tasks:
		return
	_regrown += 1
	if task_quest_id != "":
		GameState.set_fact(get_regrown_fact_key(), _regrown)
	_tween_to_task_radius()


## Fact holding regrow count, see task_quest_id.
func get_regrown_fact_key() -> String:
	return SaveKeys.SANCTUARY_REGROWN_FACT % task_quest_id


# facts, not signals from task things ∴ those can be placeholders/replaced by mods
func _on_fact_changed(key: String, _value: Variant) -> void:
	if key == regrow_fact:
		regrow()
	elif task_quest_id != "" and key == QuestData.get_stage_fact_key(task_quest_id):
		var quest_tasks: int = clampi(QuestData.get_saved_stage(task_quest_id) - task_quest_first_stage, 0, shrink_profile.tasks)
		while _tasks_done < quest_tasks:
			complete_task()


func _load_saved_tasks() -> void:
	var stage: int = QuestData.get_saved_stage(task_quest_id)
	_tasks_done = clampi(stage - task_quest_first_stage, 0, shrink_profile.tasks)
	_regrown = mini(GameState.get_fact(get_regrown_fact_key(), 0), _tasks_done)
	_set_sanctuary_radius(_get_task_radius())
	if _tasks_done >= shrink_profile.tasks:
		_kill_sanctuary()


func _kill_sanctuary() -> void:
	# off emits body_exited ∴ drain pause stays balanced
	set_deferred(&"monitoring", false)
	disc.hide()
	died.emit()


func _get_task_radius() -> float:
	return maxf(_start_radius * (1.0 - float(_tasks_done - _regrown) / shrink_profile.tasks), 0.01)


func _tween_to_task_radius() -> Tween:
	if _radius_tween:
		_radius_tween.kill()
	_radius_tween = create_tween()
	_radius_tween.tween_method(_set_sanctuary_radius, _shape.radius, _get_task_radius(), shrink_profile.shrink_time)
	return _radius_tween


func _set_sanctuary_radius(radius: float) -> void:
	_shape.radius = radius
	disc.radius = radius
