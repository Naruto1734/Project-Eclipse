class_name TouchLookPad
extends Control

signal look_delta(delta: Vector2)
signal pressed_changed(is_pressed: bool)

@export var sensitivity: float = 1.0

var _pointer_index: int = -1
var _last_pos: Vector2 = Vector2.ZERO
var _pressed: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _pointer_index == -1:
				_pointer_index = t.index
				_last_pos = t.position
				_set_pressed(true)
				accept_event()
		else:
			if t.index == _pointer_index:
				_pointer_index = -1
				_set_pressed(false)
				accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if _pointer_index == -1:
				_pointer_index = 1001
				_last_pos = mb.position
				_set_pressed(true)
				accept_event()
		else:
			if _pointer_index == 1001:
				_pointer_index = -1
				_set_pressed(false)
				accept_event()

func _input(event: InputEvent) -> void:
	if _pointer_index == -1:
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _pointer_index:
			var delta: Vector2 = drag.position - _last_pos
			_last_pos = drag.position
			look_delta.emit(delta * sensitivity)
			accept_event()
	elif event is InputEventMouseMotion and _pointer_index == 1001:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var delta: Vector2 = motion.global_position - (global_position + _last_pos)
			# Use relative when available for mouse drag.
			delta = motion.relative
			_last_pos = motion.position
			look_delta.emit(delta * sensitivity)
			accept_event()

func _set_pressed(value: bool) -> void:
	if _pressed == value:
		return
	_pressed = value
	pressed_changed.emit(_pressed)

func set_visible_by_mobile(visible_mobile: bool) -> void:
	visible = visible_mobile
	mouse_filter = Control.MOUSE_FILTER_STOP if visible_mobile else Control.MOUSE_FILTER_IGNORE
	set_process_input(visible_mobile)
	if not visible_mobile:
		_pointer_index = -1
		_set_pressed(false)
