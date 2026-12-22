# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## UI size settings (options > video), applied to whole UI.
## UI scale = [member Window.content_scale_factor], from window size (auto)/slider, always <= get_max_ui_scale.
## Text size /area multiplies font sizes of project theme, overrides on nodes stay as they are.
## Options menu is Maaack scene ∴ its controls are found by config key when they enter tree.
extends Node

## 1.0 = 100%.
const UI_SCALE_RANGE: Vector2 = Vector2(0.5, 2.0)
const TEXT_SCALE_RANGE: Vector2 = Vector2(0.75, 2.0)
const SCALE_STEP: float = 0.05
## Auto: default font is this part of screen height.
const AUTO_TEXT_SCREEN_FRACTION: float = 1.05 / 40.0
## Auto: default font is at least this many screen pixels, unless UI would not fit.
const AUTO_MIN_TEXT_PIXELS: float = 16.8
## Smallest area (base pixels) whole UI fits in ∴ fixed boxes (custom_minimum_size) must stay under it.
const UI_FIT_SIZE: Vector2 = Vector2(1280, 720)
## Part of window UI_FIT_SIZE may fill.
const UI_FIT_MARGIN: float = 0.95
## Text size key > theme type prefix of its area. Every other type + default font size = menu.
const TEXT_SCALE_PREFIXES: Dictionary[StringName, String] = {
	GameSettings.DIALOGUE_TEXT_SCALE_KEY: "Dialogue",
	GameSettings.HUD_TEXT_SCALE_KEY: "Hud",
}
# on slider ∴ release applies, not every drag step
const _DRAGGING_META: StringName = &"ui_scale_is_dragging"

# theme type > size name > size in game_theme.tres, read once ∴ text size never compounds
var _base_font_sizes: Dictionary[String, Dictionary] = {}
var _base_default_font_size: int = ThemeDB.fallback_font_size
var _ui_scale_slider: HSlider


func _ready() -> void:
	_read_base_font_sizes()
	apply_ui_scale()
	for area_key: StringName in GameSettings.TEXT_SCALE_KEYS:
		apply_text_scale(GameSettings.get_text_scale(area_key), area_key)
	get_tree().root.size_changed.connect(_on_window_size_changed)
	get_tree().node_added.connect(_on_node_added)


## AUTO_TEXT_SCREEN_FRACTION + AUTO_MIN_TEXT_PIXELS, capped by get_max_ui_scale.
## base_size = project viewport size, font_size in base pixels.
static func get_auto_ui_scale(window_size: Vector2, base_size: Vector2, font_size: float) -> float:
	var text_pixels: float = maxf(window_size.y * AUTO_TEXT_SCREEN_FRACTION, AUTO_MIN_TEXT_PIXELS)
	var readable: float = text_pixels / (font_size * _get_stretch(window_size, base_size))
	return clampf(readable, UI_SCALE_RANGE.x, get_max_ui_scale(window_size, base_size))


## Biggest one where UI_FIT_SIZE fits window_size, in UI_SCALE_RANGE.
static func get_max_ui_scale(window_size: Vector2, base_size: Vector2) -> float:
	var fit_size: Vector2 = UI_FIT_SIZE * _get_stretch(window_size, base_size)
	var fit: float = UI_FIT_MARGIN * minf(window_size.x / fit_size.x, window_size.y / fit_size.y)
	return clampf(fit, UI_SCALE_RANGE.x, UI_SCALE_RANGE.y)


# screen pixels /base pixel before content scale (canvas_items + expand)
static func _get_stretch(window_size: Vector2, base_size: Vector2) -> float:
	return minf(window_size.x / base_size.x, window_size.y / base_size.y)


## From auto/saved slider.
func apply_ui_scale() -> void:
	if GameSettings.is_ui_scale_auto():
		get_tree().root.content_scale_factor = _get_auto_ui_scale_for_window()
	else:
		_apply_ui_scale_slider(GameSettings.get_ui_scale())


## area_key = one of [constant GameSettings.TEXT_SCALE_KEYS], 1.0 = sizes in game_theme.tres.
func apply_text_scale(value: float, area_key: StringName) -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	if not theme:
		return
	if area_key == GameSettings.MENU_TEXT_SCALE_KEY:
		theme.default_font_size = roundi(_base_default_font_size * value)
	for type: String in _base_font_sizes:
		if _get_text_scale_area(type) != area_key:
			continue
		for size_name: String in _base_font_sizes[type]:
			theme.set_font_size(size_name, type, roundi(_base_font_sizes[type][size_name] * value))


func _get_text_scale_area(type: String) -> StringName:
	for area_key: StringName in TEXT_SCALE_PREFIXES:
		if type.begins_with(TEXT_SCALE_PREFIXES[area_key]):
			return area_key
	return GameSettings.MENU_TEXT_SCALE_KEY


func _get_auto_ui_scale_for_window() -> float:
	return get_auto_ui_scale(Vector2(get_tree().root.size), _get_base_size(), _base_default_font_size)


func _get_max_ui_scale_for_window() -> float:
	return get_max_ui_scale(Vector2(get_tree().root.size), _get_base_size())


func _get_base_size() -> Vector2:
	return Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"),
	)


func _read_base_font_sizes() -> void:
	var theme: Theme = ThemeDB.get_project_theme()
	if not theme:
		Log.error("no project theme (gui/theme/custom), text size does nothing")
		return
	if theme.has_default_font_size():
		_base_default_font_size = theme.default_font_size
	for type: String in theme.get_font_size_type_list():
		_base_font_sizes[type] = {}
		for size_name: String in theme.get_font_size_list(type):
			_base_font_sizes[type][size_name] = theme.get_font_size(size_name, type)


func _on_window_size_changed() -> void:
	_set_ui_scale_slider_max()
	apply_ui_scale()


# control children exist before _ready of control ∴ range is set before it reads config
func _on_node_added(node: Node) -> void:
	var option: OptionControl = node as OptionControl
	# ready = re-entered tree (menu reopened/moved), already set up
	if not option or option.is_node_ready():
		return
	# GameSettings keys are StringName, option key is String
	var key: StringName = option.key
	match key:
		GameSettings.UI_SCALE_KEY:
			_ui_scale_slider = _setup_scale_slider(option, UI_SCALE_RANGE, _apply_ui_scale_slider)
			if _ui_scale_slider:
				_ui_scale_slider.editable = not GameSettings.is_ui_scale_auto()
				_set_ui_scale_slider_max()
		GameSettings.MENU_TEXT_SCALE_KEY, GameSettings.DIALOGUE_TEXT_SCALE_KEY, GameSettings.HUD_TEXT_SCALE_KEY:
			_setup_scale_slider(option, TEXT_SCALE_RANGE, apply_text_scale.bind(key))
		GameSettings.UI_SCALE_AUTO_KEY:
			option.setting_changed.connect(_on_ui_scale_auto_changed)


# value from slider ∵ Maaack saves config after this runs. Can be over max after window shrank ∴ capped here too
func _apply_ui_scale_slider(value: float) -> void:
	if not GameSettings.is_ui_scale_auto():
		get_tree().root.content_scale_factor = minf(value, _get_max_ui_scale_for_window())


# snapped down ∴ top step fits too
func _set_ui_scale_slider_max() -> void:
	if is_instance_valid(_ui_scale_slider):
		_ui_scale_slider.max_value = floorf(_get_max_ui_scale_for_window() / SCALE_STEP) * SCALE_STEP


func _on_ui_scale_auto_changed(is_auto: bool) -> void:
	if is_instance_valid(_ui_scale_slider):
		_ui_scale_slider.editable = not is_auto
		# slider starts where auto was ∴ turning auto off changes nothing yet
		if not is_auto:
			_ui_scale_slider.value = snappedf(get_tree().root.content_scale_factor, SCALE_STEP)
	if is_auto:
		get_tree().root.content_scale_factor = _get_auto_ui_scale_for_window()


# apply runs on release/key press, not every drag step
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
