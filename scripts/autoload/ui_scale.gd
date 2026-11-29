# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## UI size settings (options > video), applied to whole UI. Autoload.
## UI scale: [member Window.content_scale_factor] on top of canvas_items stretch ∴ text,
## boxes + padding scale together, see Godot docs "Multiple resolutions".
## Auto (default) picks it from window size, see [method get_auto_ui_scale]. W/o auto
## slider sets it. Sliders apply on release ∴ menu doesnt jump under mouse while dragging.
## Text size: multiplies font sizes of dialogue variations in game_theme.tres (balloon,
## explanation popup, journal), see [constant TEXT_SCALED_FONT_SIZES].
## Options menu is Maaack scene ∴ its controls are found by config key when they enter
## tree + their slider range is set here, not in scene.
extends Node

## [PlayerConfig] keys in [constant AppSettings.VIDEO_SECTION], same as keys of options controls.
const UI_SCALE_KEY: String = "UIScale"
const UI_SCALE_AUTO_KEY: String = "UIScaleAuto"
const TEXT_SCALE_KEY: String = "TextScale"
## Slider ranges, 1.0 = 100%.
const UI_SCALE_RANGE: Vector2 = Vector2(0.5, 2.0)
const TEXT_SCALE_RANGE: Vector2 = Vector2(0.75, 2.0)
## Slider step, 0.05 = 5%.
const SCALE_STEP: float = 0.05
## Auto: default font is this part of screen height.
const AUTO_TEXT_SCREEN_FRACTION: float = 1.05 / 40.0
## Auto: default font never smaller than this many screen pixels, unless menu would not fit.
const AUTO_MIN_TEXT_PIXELS: float = 16.8
## Auto: biggest UI box (custom_minimum_size of PauseMenu in pause_menu.tscn) always fits.
const AUTO_FIT_SIZE: Vector2 = Vector2(1800, 1000)
## Auto: part of window [constant AUTO_FIT_SIZE] may fill.
const AUTO_FIT_MARGIN: float = 0.95
## Theme type > font size names text size multiplies.
const TEXT_SCALED_FONT_SIZES: Dictionary[StringName, Array] = {
	&"DialogueText": [&"normal_font_size", &"bold_font_size", &"italics_font_size"],
	&"DialogueBody": [&"font_size"],
	&"DialogueTitle": [&"font_size"],
	&"DialogueHint": [&"font_size"],
	&"DialogueButton": [&"font_size"],
}
# drag state on slider ∴ release applies, not every drag step
const _DRAGGING_META: StringName = &"ui_scale_is_dragging"

# theme type > size name > font size from game_theme.tres, read once ∴ text size never compounds
var _base_font_sizes: Dictionary[StringName, Dictionary] = {}
var _ui_scale_slider: HSlider


func _ready() -> void:
	_read_base_font_sizes()
	apply_ui_scale()
	apply_text_scale(_get_video_config(TEXT_SCALE_KEY, 1.0))
	get_tree().root.size_changed.connect(_on_window_size_changed)
	get_tree().node_added.connect(_on_node_added)


## Auto UI scale for [param window_size]: default font ([param font_size] base pixels) is
## [constant AUTO_TEXT_SCREEN_FRACTION] of screen height + >= [constant AUTO_MIN_TEXT_PIXELS],
## but [constant AUTO_FIT_SIZE] always fits. [param base_size] = project viewport size.
static func get_auto_ui_scale(window_size: Vector2, base_size: Vector2, font_size: float) -> float:
	# canvas_items + expand: 1 base pixel = this many screen pixels before content scale
	var stretch: float = minf(window_size.x / base_size.x, window_size.y / base_size.y)
	var text_pixels: float = maxf(window_size.y * AUTO_TEXT_SCREEN_FRACTION, AUTO_MIN_TEXT_PIXELS)
	var readable: float = text_pixels / (font_size * stretch)
	var fit_size: Vector2 = AUTO_FIT_SIZE * stretch
	var fit: float = AUTO_FIT_MARGIN * minf(window_size.x / fit_size.x, window_size.y / fit_size.y)
	return clampf(minf(readable, fit), UI_SCALE_RANGE.x, UI_SCALE_RANGE.y)


## Applies auto/saved slider UI scale to root window.
func apply_ui_scale() -> void:
	if _get_video_config(UI_SCALE_AUTO_KEY, true):
		get_tree().root.content_scale_factor = _get_auto_ui_scale_for_window()
	else:
		get_tree().root.content_scale_factor = _get_video_config(UI_SCALE_KEY, 1.0)


## Multiplies dialogue font sizes by [param value], 1.0 = sizes in game_theme.tres.
func apply_text_scale(value: float) -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	for type: StringName in _base_font_sizes:
		for size_name: StringName in _base_font_sizes[type]:
			theme.set_font_size(size_name, type, roundi(_base_font_sizes[type][size_name] * value))


func _get_auto_ui_scale_for_window() -> float:
	var base_size: Vector2 = Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"),
	)
	var theme: Theme = ThemeDB.get_project_theme()
	var font_size: float = theme.default_font_size if theme else ThemeDB.fallback_font_size
	return get_auto_ui_scale(Vector2(get_tree().root.size), base_size, font_size)


func _get_video_config(key: String, default: Variant) -> Variant:
	return PlayerConfig.get_config(AppSettings.VIDEO_SECTION, key, default)


func _read_base_font_sizes() -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	if not theme:
		Log.error("no project theme (gui/theme/custom), text size does nothing")
		return
	for type: StringName in TEXT_SCALED_FONT_SIZES:
		_base_font_sizes[type] = {}
		for size_name: StringName in TEXT_SCALED_FONT_SIZES[type]:
			if theme.has_font_size(size_name, type):
				_base_font_sizes[type][size_name] = theme.get_font_size(size_name, type)
			else:
				Log.error("game theme has no %s/font_sizes/%s, text size skips it" % [type, size_name])


func _on_window_size_changed() -> void:
	if _get_video_config(UI_SCALE_AUTO_KEY, true):
		apply_ui_scale()


# control children exist before _ready of control ∴ range is set before it reads config
func _on_node_added(node: Node) -> void:
	var option: OptionControl = node as OptionControl
	# ready = re-entered tree (menu reopened/moved), already set up
	if not option or option.is_node_ready():
		return
	match option.key:
		UI_SCALE_KEY:
			_ui_scale_slider = _setup_scale_slider(option, UI_SCALE_RANGE, _apply_ui_scale_slider)
			if _ui_scale_slider:
				_ui_scale_slider.editable = not _get_video_config(UI_SCALE_AUTO_KEY, true)
		TEXT_SCALE_KEY:
			_setup_scale_slider(option, TEXT_SCALE_RANGE, apply_text_scale)
		UI_SCALE_AUTO_KEY:
			option.setting_changed.connect(_on_ui_scale_auto_changed)


# value from slider, config may not be saved yet ∵ Maaack saves after this runs
func _apply_ui_scale_slider(value: float) -> void:
	if not _get_video_config(UI_SCALE_AUTO_KEY, true):
		get_tree().root.content_scale_factor = value


func _on_ui_scale_auto_changed(is_auto: bool) -> void:
	if is_instance_valid(_ui_scale_slider):
		_ui_scale_slider.editable = not is_auto
		# slider starts where auto was ∴ turning auto off changes nothing yet
		if not is_auto:
			_ui_scale_slider.value = snappedf(get_tree().root.content_scale_factor, SCALE_STEP)
	if is_auto:
		get_tree().root.content_scale_factor = _get_auto_ui_scale_for_window()


# apply gets value on release/key press, not every drag step
func _setup_scale_slider(option: OptionControl, value_range: Vector2, apply: Callable) -> HSlider:
	var slider: HSlider = option.get_node_or_null(^"HSlider") as HSlider
	if not slider:
		Log.error("%s: no HSlider child, %s not applied" % [option.name, option.key])
		return null
	slider.min_value = value_range.x
	slider.max_value = value_range.y
	slider.step = SCALE_STEP
	slider.tick_count = 0
	var value_label: Label = Label.new()
	value_label.custom_minimum_size.x = 90
	option.add_child.call_deferred(value_label)
	slider.set_meta(_DRAGGING_META, false)
	slider.value_changed.connect(_on_slider_value_changed.bind(slider, value_label, apply))
	slider.drag_started.connect(slider.set_meta.bind(_DRAGGING_META, true))
	slider.drag_ended.connect(_on_slider_drag_ended.bind(slider, apply))
	_on_slider_value_changed(slider.value, slider, value_label, Callable())
	return slider


func _on_slider_value_changed(value: float, slider: HSlider, value_label: Label, apply: Callable) -> void:
	value_label.text = "%d%%" % roundi(value * 100.0)
	# keys + clicks w/o drag apply at once
	if apply.is_valid() and not slider.get_meta(_DRAGGING_META):
		apply.call(value)


func _on_slider_drag_ended(_value_changed: bool, slider: HSlider, apply: Callable) -> void:
	slider.set_meta(_DRAGGING_META, false)
	apply.call(slider.value)
