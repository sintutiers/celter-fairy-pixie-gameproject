# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Dialogue Manager balloon + tags. [code][#sanity_glitch][/code] = text of line trembles + flickers,
## [code][#jumpscare][/code] = slams jumpscare_texture over screen. Use rarely, if every line glitches it stops meaning anything.
## Favor, debt or part of player changed hands = screen dims + short silence before next line.
## [codeblock]
## Fairy: [#sanity_glitch] There you are.
## [/codeblock]
## ⚠ Tag goes right after character name, before [code]Fairy:[/code] it breaks name.
class_name DialogueBalloon
# generated script has ∅ class_name ∴ by path
extends "res://scenes/balloon.gd"

const GLITCH_TAG: String = "sanity_glitch"
const JUMPSCARE_TAG: String = "jumpscare"
## Other tag in .dialogue = typo, see [method ContentChecks.check_dialogue_files].
const TAGS: Array[String] = [GLITCH_TAG, JUMPSCARE_TAG]
## Change of these = deal.
const DEAL_FACT_PREFIXES: Array[String] = [
	SaveKeys.FAVOR_FACT_PREFIX,
	SaveKeys.DEBT_FACT_PREFIX,
	SaveKeys.LOST_FACT_PREFIX,
]

## Max tilt, in degrees.
@export var glitch_angle: float = 0.8
## Max part of alpha flicker takes away. Kept low ∴ it never becomes strobe.
@export_range(0.0, 1.0) var glitch_flicker: float = 0.35
## Seconds between jitters.
@export var glitch_interval: float = 0.08
@export_group("Deal")
## ∅ = silent.
@export var deal_sound: AudioStream
## Seconds of silence before next line, 0 = no deal effect.
@export var deal_pause_time: float = 0.7
@export_range(0.0, 1.0) var deal_dim: float = 0.6
## Seconds, in + out.
@export var deal_dim_time: float = 0.25

@export_group("Jumpscare")
@export var jumpscare_texture: Texture2D
## ∅ = silent.
@export var jumpscare_sound: AudioStream
## Seconds before fading.
@export var jumpscare_duration: float = 0.7
## Pixels, fades out over jumpscare_duration.
@export var jumpscare_shake: float = 40.0
## Slams down to 1.0 from here.
@export var jumpscare_start_scale: float = 1.5
## Fades to white.
@export var jumpscare_start_color: Color = Color(1.0, 0.25, 0.25)
## Seconds.
@export var jumpscare_slam_time: float = 0.12
## Seconds jumpscare_start_color takes to fade.
@export var jumpscare_color_time: float = 0.25
## Seconds, after jumpscare_duration.
@export var jumpscare_fade_time: float = 0.2

var _is_glitching: bool = false
var _glitch_timer: float = 0.0
var _is_deal_pending: bool = false


func _ready() -> void:
	super()
	GameState.events.fact_changed.connect(_on_fact_changed)
	responses_menu.child_entered_tree.connect(_on_responses_menu_child_entered_tree)
	# base balloon only shows/hides menu itself
	responses_menu.visibility_changed.connect(func() -> void: %ResponsesPanel.visible = responses_menu.visible)


func apply_dialogue_line() -> void:
	if _is_deal_pending:
		_is_deal_pending = false
		await _play_deal()
	_is_glitching = dialogue_line.has_tag(GLITCH_TAG)
	if not _is_glitching:
		dialogue_label.rotation = 0.0
		dialogue_label.modulate.a = 1.0
	if dialogue_line.has_tag(JUMPSCARE_TAG):
		_play_jumpscare()
	await super()


# mutations run before their next line is applied ∴ only remembered here
func _on_fact_changed(key: String, _value: Variant) -> void:
	if deal_pause_time <= 0.0:
		return
	for prefix: String in DEAL_FACT_PREFIXES:
		if key.begins_with(prefix):
			_is_deal_pending = true


# first child ∴ drawn under balloon
func _play_deal() -> void:
	# old options could be picked again during pause
	responses_menu.hide()
	balloon.hide()
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color.BLACK
	overlay.modulate.a = 0.0
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	move_child(overlay, 0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if deal_sound:
		SoundManager.stop_sound(deal_sound)
		SoundManager.play_sound(deal_sound)
		GameLog.write(&"audio", "play", deal_sound.resource_path.get_file())
	var tween: Tween = overlay.create_tween()
	tween.tween_property(overlay, ^"modulate:a", deal_dim, deal_dim_time)
	tween.tween_interval(deal_pause_time)
	tween.tween_property(overlay, ^"modulate:a", 0.0, deal_dim_time)
	tween.tween_callback(overlay.queue_free)
	await get_tree().create_timer(deal_dim_time + deal_pause_time).timeout


func _on_responses_menu_response_selected(response: DialogueResponse) -> void:
	GameLog.write(&"dialogue", "picked", response.text)
	super(response)


# menu sets text, disabled + "response" meta before add_child
func _on_responses_menu_child_entered_tree(node: Node) -> void:
	if DebugCommands.is_explaining and node is Button:
		ExplainFeed.annotate_response_button(node as Button, dialogue_resource)


func _process(delta: float) -> void:
	super(delta)
	if not _is_glitching:
		return
	_glitch_timer -= delta
	if _glitch_timer > 0.0:
		return
	_glitch_timer = glitch_interval
	# containers dont touch rotation/modulate
	dialogue_label.pivot_offset = dialogue_label.size / 2.0
	dialogue_label.rotation = deg_to_rad(randf_range(-glitch_angle, glitch_angle))
	dialogue_label.modulate.a = 1.0 - randf() * glitch_flicker


# added last ∴ drawn over balloon, ignores mouse ∴ line can still be clicked through
func _play_jumpscare() -> void:
	if not jumpscare_texture:
		Log.error("jumpscare tag but balloon has no jumpscare_texture")
		return
	var overlay: TextureRect = TextureRect.new()
	overlay.texture = jumpscare_texture
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.pivot_offset = overlay.size / 2.0
	overlay.scale = Vector2.ONE * jumpscare_start_scale
	overlay.modulate = jumpscare_start_color
	if jumpscare_sound:
		SoundManager.stop_sound(jumpscare_sound)
		SoundManager.play_sound(jumpscare_sound)
		GameLog.write(&"audio", "play", jumpscare_sound.resource_path.get_file())
	var tween: Tween = overlay.create_tween()
	tween.tween_property(overlay, ^"scale", Vector2.ONE, jumpscare_slam_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(overlay, ^"modulate", Color.WHITE, jumpscare_color_time)
	tween.parallel().tween_method(_shake_jumpscare.bind(overlay), 1.0, 0.0, jumpscare_duration)
	tween.tween_property(overlay, ^"modulate:a", 0.0, jumpscare_fade_time)
	tween.tween_callback(overlay.queue_free)


func _shake_jumpscare(strength: float, overlay: TextureRect) -> void:
	overlay.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * jumpscare_shake * strength
