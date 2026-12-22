# SPDX-FileCopyrightText: 2026 Dean Henny Anton Lemans <deanlemans@mailbox.org>
# SPDX-License-Identifier: EUPL-1.2
## Base class for input sources, override _build_input_frame. Used as is, it plays frames back, see [InputReplay].
class_name InputComponent
extends Component

## One /physics frame, input is empty after last one.
## ⚠ Only used up when someone calls get_frame ∴ caller must ask every physics frame to stay in step.
var frames: Array[InputFrame] = []

var _frame: InputFrame
var _frame_index: int = -1
var _next_frame_index: int = 0


## ⚠ Only call from physics code: cached /physics frame ∴ every caller gets same object.
func get_frame() -> InputFrame:
	var index: int = Engine.get_physics_frames()
	if index != _frame_index:
		_frame_index = index
		_frame = _build_input_frame()
	return _frame


## Called <= once /physics frame.
func _build_input_frame() -> InputFrame:
	if _next_frame_index >= frames.size():
		return InputFrame.new()
	var frame: InputFrame = frames[_next_frame_index]
	_next_frame_index += 1
	return frame
