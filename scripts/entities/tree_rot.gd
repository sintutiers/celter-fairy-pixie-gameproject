# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Rot climbing tree ([code]tree_rot.gdshader[/code] on its parts) by stage of quest_id: start_rot before
## first task, full (dead) after tasks. Glow light fades w/ it. Tweens on change, set at once on load.
## Reads quest stage fact ∴ works for placeholder/mod replaced task things, same as [ShrinkingSanctuary].
class_name TreeRot
extends Node

## Quest whose stages are tasks, see [ShrinkingSanctuary].
@export var quest_id: String = "feed_tree"
## Stage of first task, earlier stages = start_rot.
@export var first_task_stage: int = 1
@export var tasks: int = 3
## Parts w/ rot shader under it get rot_line.
@export var visual: Node3D
## Light that dims to ∅ as tree rots.
@export var glow: Light3D
## Height above visual where rot stops when full, in metres.
@export var height: float = 12.5
## Rot before first task, 0 to 1 ∴ tree already looks sick.
@export_range(0.0, 1.0) var start_rot: float = 0.15
## Seconds rot climbs /task.
@export var climb_time: float = 3.0

var _rot: float = 0.0
# parts w/ ShaderMaterial, eyes etc keep their own
var _rot_parts: Array[MeshInstance3D] = []
var _glow_energy: float = 0.0
var _tween: Tween


func _ready() -> void:
	if not visual or not glow:
		Log.error("%s: needs visual + glow" % name)
		return
	_glow_energy = glow.light_energy
	for part: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh_part: MeshInstance3D = part as MeshInstance3D
		var material: Material = mesh_part.material_override if mesh_part.material_override else mesh_part.mesh.surface_get_material(0)
		if material is ShaderMaterial:
			_rot_parts.append(mesh_part)
	if _rot_parts.is_empty():
		Log.error("%s: no part under %s w/ rot ShaderMaterial, rot never shows" % [name, visual.name])
	_set_rot(_get_saved_rot())
	GameState.events.fact_changed.connect(_on_fact_changed)


func _on_fact_changed(key: String, _value: Variant) -> void:
	if key != QuestData.get_stage_fact_key(quest_id):
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_rot, _rot, _get_saved_rot(), climb_time)


func _get_saved_rot() -> float:
	var tasks_done: int = clampi(QuestData.get_saved_stage(quest_id) - first_task_stage, 0, tasks)
	return lerpf(start_rot, 1.0, float(tasks_done) / tasks)


func _set_rot(rot: float) -> void:
	_rot = rot
	glow.light_energy = _glow_energy * (1.0 - rot)
	var rot_line: float = visual.global_position.y + rot * height
	for part: MeshInstance3D in _rot_parts:
		part.set_instance_shader_parameter(&"rot_line", rot_line)
