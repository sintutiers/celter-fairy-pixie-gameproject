# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Stage directions for cutscenes, [member PlayerApi.stage] ∴ every dialogue has them:
## [codeblock]
## $> stage.look_at("Tree", 1.5)
## Tree: You came back.
## $> stage.fade_out(0.5)
## $> stage.move_player("ByTheWell")
## $> stage.fade_in(0.5)
## [/codeblock]
## Dialogue waits until direction is done. Names = node names in level, must be unique there, wrong one = error + ∅ happens.
## Camera, fade + HUD reset when dialogue ends ∴ player never stays stuck in any.
## For cutscene on walk in: [InteractableThing] w/ auto + dialogue.
class_name Stage
extends RefCounted

## Above every zone camera, see [member CameraZone.active_priority].
const SHOT_PRIORITY: int = 20
## Under balloon (100), over HUD ∴ text shows on black.
const FADE_LAYER: int = 99
## Seconds, in + out.
const TITLE_FADE_SECONDS: float = 0.8
## Seconds /pulse. Slow ∴ it never becomes strobe.
const TITLE_PULSE_SECONDS: float = 1.5
const TITLE_PULSE_ALPHA: float = 0.35
const TITLE_FONT_SIZE: int = 72

var _body: CharacterBody3D
var _shot_camera: PhantomCamera3D
var _fade: ColorRect
var _hidden_hud: CanvasLayer


func _init(body: CharacterBody3D) -> void:
	_body = body
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)


#region Camera
## Turns camera from where it is now, seconds long.
func look_at(node_name: String, seconds: float = 1.0) -> void:
	var target: Node3D = _find_in_level(node_name)
	var shot: PhantomCamera3D = _take_shot_camera() if target else null
	if shot:
		await _move_shot_camera(shot.global_transform.looking_at(target.global_position), seconds)


## Camera ends up at spot, looks along its -z.
func move_camera(spot_name: String, seconds: float = 1.0) -> void:
	var spot: Node3D = _find_in_level(spot_name)
	var shot: PhantomCamera3D = _take_shot_camera() if spot else null
	if shot:
		await _move_shot_camera(spot.global_transform.orthonormalized(), seconds)


## Back to camera behind player, doesnt wait for it.
func return_camera() -> void:
	if is_instance_valid(_shot_camera):
		_shot_camera.set_priority(0)
#endregion


#region Fade
func fade_out(seconds: float = 0.5) -> void:
	if not is_instance_valid(_fade):
		_add_fade()
	await _fade_to(1.0, seconds)


func fade_in(seconds: float = 0.5) -> void:
	if is_instance_valid(_fade):
		await _fade_to(0.0, seconds)
#endregion


#region Text + HUD
## Big pulsing text low on screen, over fade. Waits until its gone: seconds + both fades.
func show_title(text: String, seconds: float = 3.0) -> void:
	if not is_instance_valid(_fade):
		_add_fade()
	var title: Label = Label.new()
	title.text = text
	title.theme_type_variation = &"HudTitle"
	title.add_theme_font_size_override(&"font_size", TITLE_FONT_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.modulate.a = 0.0
	_fade.get_parent().add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.set_anchor_and_offset(SIDE_TOP, 0.6, 0.0)
	title.set_anchor_and_offset(SIDE_BOTTOM, 0.9, 0.0)
	var pulses: int = maxi(1, roundi(seconds / TITLE_PULSE_SECONDS))
	var half_pulse: float = seconds / pulses / 2.0
	var tween: Tween = title.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(title, ^"modulate:a", 1.0, TITLE_FADE_SECONDS)
	for _pulse: int in pulses:
		tween.tween_property(title, ^"modulate:a", TITLE_PULSE_ALPHA, half_pulse)
		tween.tween_property(title, ^"modulate:a", 1.0, half_pulse)
	tween.tween_property(title, ^"modulate:a", 0.0, TITLE_FADE_SECONDS)
	await tween.finished
	title.queue_free()


## Back when dialogue ends.
func hide_hud() -> void:
	_hidden_hud = _get_level().find_children("HUD", "CanvasLayer", true, false).pop_front() as CanvasLayer
	if _hidden_hud:
		_hidden_hud.hide()
#endregion


#region Moving
## Feet land on spot. Instant ∴ fade out first.
func move_player(spot_name: String) -> void:
	var spot: Node3D = _find_in_level(spot_name)
	if spot:
		teleport_player_to(spot)


## Slides thing to spot, its origin lands there.
func move_thing(thing_name: String, spot_name: String, seconds: float = 0.0) -> void:
	var thing: Node3D = _find_in_level(thing_name)
	var spot: Node3D = _find_in_level(spot_name)
	if not thing or not spot:
		return
	var tween: Tween = thing.create_tween()
	tween.tween_property(thing, ^"global_position", spot.global_position, seconds)
	await tween.finished


## Same as move_player, for scripts.
func teleport_player_to(spot: Node3D) -> void:
	_body.velocity = Vector3.ZERO
	# player origin = 1 m above its feet
	teleport_player_by(spot.global_position + Vector3.UP - _body.global_position)


## Camera keeps its place relative to player + speed stays ∴ jump between 2 same looking places cant be seen.
func teleport_player_by(offset: Vector3) -> void:
	_body.global_position += offset
	for node: Node in _body.get_tree().get_nodes_in_group(PlayerSpawner.PLAYER_CAMERA_GROUP):
		var camera: PhantomCamera3D = node as PhantomCamera3D
		# addon hangs camera under spring arm that follows w/ lag ∴ else it flies after player
		var spring_arm: SpringArm3D = camera.get_parent() as SpringArm3D if camera else null
		if spring_arm and camera.follow_target == _body:
			spring_arm.global_position += offset
#endregion


#region Helpers
func _get_level() -> Node:
	return _body.owner if _body.owner else _body.get_parent()


func _find_in_level(node_name: String) -> Node3D:
	# owned off ∴ things made in code are found too
	var found: Array[Node] = _get_level().find_children(node_name, "Node3D", true, false)
	if found.size() == 1:
		return found[0] as Node3D
	Log.error("stage: %d nodes named \"%s\" in %s, needs exactly 1" % [found.size(), node_name, _get_level().name])
	return null


# starts where camera is now ∴ taking over cant be seen
func _take_shot_camera() -> PhantomCamera3D:
	var camera: Camera3D = _body.get_viewport().get_camera_3d()
	if not camera:
		Log.error("stage: level has no active Camera3D")
		return null
	if not is_instance_valid(_shot_camera):
		_add_shot_camera()
	if _shot_camera.get_priority() != SHOT_PRIORITY:
		_shot_camera.global_transform = camera.global_transform.orthonormalized()
		_shot_camera.set_priority(SHOT_PRIORITY)
	return _shot_camera


func _add_shot_camera() -> void:
	var profile: CameraProfile = Profile.load_by_id(PlayerCameraTuning.DEFAULT_PROFILE_ID) as CameraProfile
	_shot_camera = PhantomCamera3D.new()
	_shot_camera.name = "StageCamera"
	_shot_camera.camera_3d_resource = Camera3DResource.new()
	_shot_camera.camera_3d_resource.fov = profile.fov
	# moved by _move_shot_camera, addon would blend on top of it
	_shot_camera.tween_resource = PhantomCameraTween.new()
	_shot_camera.tween_resource.duration = 0.0
	_get_level().add_child(_shot_camera)


func _move_shot_camera(target: Transform3D, seconds: float) -> void:
	var tween: Tween = _shot_camera.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_shot_camera, ^"global_transform", target, seconds)
	await tween.finished


func _add_fade() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "StageFade"
	layer.layer = FADE_LAYER
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_get_level().add_child(layer)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fade_to(alpha: float, seconds: float) -> void:
	var tween: Tween = _fade.create_tween()
	tween.tween_property(_fade, ^"modulate:a", alpha, seconds)
	await tween.finished


func _on_dialogue_ended(_dialogue: DialogueResource) -> void:
	return_camera()
	if is_instance_valid(_hidden_hud):
		_hidden_hud.show()
	# else it fights fade of door that opened after its dialogue
	if is_instance_valid(_fade) and _fade.modulate.a > 0.0:
		fade_in()
#endregion
