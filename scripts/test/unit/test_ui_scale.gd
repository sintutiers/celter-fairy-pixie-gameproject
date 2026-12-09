# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Auto UI scale of [code]UIScale[/code] autoload: same readable text on every screen size, menu always fits.
extends GutTest

const BASE_SIZE: Vector2 = Vector2(1920, 1080)
const FONT_SIZE: float = 33.0


#region Tests
func test_text_is_same_part_of_screen_on_every_16_9_size() -> void:
	var full_hd: float = UIScale.get_auto_ui_scale(Vector2(1920, 1080), BASE_SIZE, FONT_SIZE)
	assert_almost_eq(UIScale.get_auto_ui_scale(Vector2(1280, 720), BASE_SIZE, FONT_SIZE), full_hd, 0.001)
	assert_almost_eq(UIScale.get_auto_ui_scale(Vector2(3840, 2160), BASE_SIZE, FONT_SIZE), full_hd, 0.001)


func test_full_hd_text_is_screen_fraction() -> void:
	var scale: float = UIScale.get_auto_ui_scale(BASE_SIZE, BASE_SIZE, FONT_SIZE)
	assert_almost_eq(FONT_SIZE * scale, BASE_SIZE.y * UIScale.AUTO_TEXT_SCREEN_FRACTION, 0.01)


func test_tiny_window_keeps_text_readable_but_menu_fits() -> void:
	var window: Vector2 = Vector2(640, 360)
	var scale: float = UIScale.get_auto_ui_scale(window, BASE_SIZE, FONT_SIZE)
	var stretch: float = window.y / BASE_SIZE.y
	assert_lte(UIScale.UI_FIT_SIZE.x * stretch * scale, window.x, "menu fits")
	assert_gt(scale, UIScale.get_auto_ui_scale(BASE_SIZE, BASE_SIZE, FONT_SIZE), "text grows past screen fraction")


func test_max_scale_keeps_fit_size_in_window() -> void:
	for window: Vector2 in [Vector2(1920, 1080), Vector2(1280, 1024), Vector2(3440, 1440)]:
		var stretch: float = minf(window.x / BASE_SIZE.x, window.y / BASE_SIZE.y)
		var scaled_fit: Vector2 = UIScale.UI_FIT_SIZE * stretch * UIScale.get_max_ui_scale(window, BASE_SIZE)
		assert_lte(scaled_fit.x, window.x, "fits width of %s" % window)
		assert_lte(scaled_fit.y, window.y, "fits height of %s" % window)


func test_scale_stays_in_slider_range() -> void:
	var scale: float = UIScale.get_auto_ui_scale(Vector2(100, 100), BASE_SIZE, FONT_SIZE)
	assert_between(scale, UIScale.UI_SCALE_RANGE.x, UIScale.UI_SCALE_RANGE.y)
#endregion
