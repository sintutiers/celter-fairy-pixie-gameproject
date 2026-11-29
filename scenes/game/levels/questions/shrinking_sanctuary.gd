# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Hub answer C (GDD hub structure): sanctuary shrinks /task done + dies after last,
## ∴ safe zone gets smaller as player does more themselves. Dying tree = only scripted unsafe.
## [method regrow] = hub upgrade (GDD: upgrade your hub world?), wins back 1 task of room.
## Needs [CylinderShape3D] in first [CollisionShape3D] child.
## @experimental: Prototype for FDD questions, see questions rooms.
class_name ShrinkingSanctuary
extends SanityArea

## Emitted when last task shrank it to ∅ + it stopped being safe.
signal died

## Tasks until it dies. Each done one takes same share of radius.
@export var tasks: int = 3
## Floor disc that shrinks w/ it.
@export var disc: CSGCylinder3D
## Seconds /shrink.
@export var shrink_time: float = 2.0

var _shape: CylinderShape3D
var _start_radius: float
var _tasks_done: int = 0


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


## Shrinks by 1 task, dies at [member tasks]. Connect [signal InteractableThing.finished] w/ unbinds 1.
func complete_task() -> void:
	_tasks_done += 1
	var tween: Tween = _tween_to_task_radius()
	if _tasks_done < tasks:
		return
	await tween.finished
	# off emits body_exited ∴ drain pause stays balanced
	set_deferred(&"monitoring", false)
	disc.hide()
	died.emit()


## Undoes 1 done task. ∅ before first task + after death ∵ death is scripted end.
## Connect [signal InteractableThing.finished] w/ unbinds 1.
func regrow() -> void:
	if _tasks_done == 0 or _tasks_done >= tasks:
		return
	_tasks_done -= 1
	_tween_to_task_radius()


func _tween_to_task_radius() -> Tween:
	var radius: float = _start_radius * (1.0 - float(_tasks_done) / tasks)
	var tween: Tween = create_tween()
	tween.tween_method(_set_radius, _shape.radius, maxf(radius, 0.01), shrink_time)
	return tween


func _set_radius(radius: float) -> void:
	_shape.radius = radius
	disc.radius = radius
