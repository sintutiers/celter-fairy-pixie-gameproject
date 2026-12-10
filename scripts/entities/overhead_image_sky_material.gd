# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Sky material w/ overhead_image_sky.gdshader that plays overhead_frames in sky in front of camera,
## made like frames of [AnimatedSprite3D]: [AtlasTexture] frames, frame durations + fps work. 1 frame = still image.
## Shaders only see whole sheet of [AtlasTexture] ∴ this passes sheet + region of current frame on.
## Image sits overhead_image_elevation_degrees above horizon where camera faces + drifts after camera when it turns.
## Always loops, keeps running while paused. Tool script ∴ editor preview plays it too (facing -Z, ∅ game camera there).
@tool
class_name OverheadImageSkyMaterial
extends ShaderMaterial

@export var overhead_frames: SpriteFrames:
	set(value):
		if overhead_frames:
			overhead_frames.changed.disconnect(_restart_overhead_animation)
		overhead_frames = value
		if overhead_frames:
			overhead_frames.changed.connect(_restart_overhead_animation)
		_restart_overhead_animation()
@export var overhead_animation: StringName = &"default":
	set(value):
		overhead_animation = value
		_restart_overhead_animation()
## Above horizon, camera sees <= half its fov (base:camera = 37.5) above it.
@export_range(0.0, 90.0) var overhead_image_elevation_degrees: float = 25.0
## How fast image catches up w/ where camera faces, /second. Low = drifts behind, 0 = stays where level starts.
@export var overhead_image_follow_speed: float = 1.0

var _animation_start_msec: int = 0
# -1 = ∅ shown yet ∴ next update always applies
var _shown_frame: int = -1
var _last_update_msec: int = 0
# yaw image is at now, radians, -Z = 0. NAN = ∅ camera seen yet ∴ first one snaps
var _image_yaw: float = NAN


func _init() -> void:
	# material has no process ∴ steps frames from render loop, connection goes w/ material when freed
	RenderingServer.frame_pre_draw.connect(_update_overhead_image)


func _update_overhead_image() -> void:
	var now_msec: int = Time.get_ticks_msec()
	_follow_camera((now_msec - _last_update_msec) / 1000.0)
	_last_update_msec = now_msec
	_show_current_overhead_frame()


# yaw only ∴ image stays upright + camera lean up/down doesnt move it
func _follow_camera(delta: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var camera: Camera3D = tree.root.get_camera_3d() if tree else null
	var camera_yaw: float = camera.global_rotation.y if camera else 0.0
	if is_nan(_image_yaw):
		_image_yaw = camera_yaw
	else:
		_image_yaw = lerp_angle(_image_yaw, camera_yaw, 1.0 - exp(-overhead_image_follow_speed * delta))
	var elevation: float = deg_to_rad(overhead_image_elevation_degrees)
	var direction: Vector3 = Vector3(-sin(_image_yaw) * cos(elevation), sin(elevation), -cos(_image_yaw) * cos(elevation))
	set_shader_parameter(&"overhead_image_direction", direction)


func _restart_overhead_animation() -> void:
	_animation_start_msec = Time.get_ticks_msec()
	_shown_frame = -1
	if not overhead_frames:
		_show_overhead_texture(null)
		return
	if not overhead_frames.has_animation(overhead_animation) or overhead_frames.get_frame_count(overhead_animation) == 0:
		Log.error("%s: overhead_frames has no animation \"%s\" w/ frames" % [resource_path, overhead_animation])
		_show_overhead_texture(null)
		return
	_show_current_overhead_frame()


func _show_current_overhead_frame() -> void:
	if not overhead_frames or not overhead_frames.has_animation(overhead_animation):
		return
	var frame: int = _get_overhead_frame_at((Time.get_ticks_msec() - _animation_start_msec) / 1000.0)
	if frame == _shown_frame:
		return
	_shown_frame = frame
	_show_overhead_texture(overhead_frames.get_frame_texture(overhead_animation, frame))


# seconds /frame = relative duration / fps, same as AnimatedSprite3D at speed 1
func _get_overhead_frame_at(seconds: float) -> int:
	var frame_count: int = overhead_frames.get_frame_count(overhead_animation)
	var frames_per_second: float = overhead_frames.get_animation_speed(overhead_animation)
	if frame_count == 0 or frames_per_second <= 0.0:
		return 0
	var total_duration: float = 0.0
	for frame: int in frame_count:
		total_duration += overhead_frames.get_frame_duration(overhead_animation, frame)
	if total_duration <= 0.0:
		return 0
	var time_in_loop: float = fmod(seconds * frames_per_second, total_duration)
	for frame: int in frame_count:
		time_in_loop -= overhead_frames.get_frame_duration(overhead_animation, frame)
		if time_in_loop < 0.0:
			return frame
	return frame_count - 1


func _show_overhead_texture(texture: Texture2D) -> void:
	var atlas_texture: AtlasTexture = texture as AtlasTexture
	if not atlas_texture:
		set_shader_parameter(&"overhead_image_sheet", texture)
		set_shader_parameter(&"overhead_image_region", Vector4.ZERO)
		return
	var region: Rect2 = atlas_texture.region
	set_shader_parameter(&"overhead_image_sheet", atlas_texture.atlas)
	set_shader_parameter(&"overhead_image_region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
