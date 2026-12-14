class_name VirtualJoystick
extends Control

signal vector_changed(value: Vector2)
signal pressed_changed(pressed: bool)
signal outer_ring_pressed(pressed: bool)

@export var radius: float = 72.0
@export var knob_radius: float = 28.0
@export var deadzone: float = 0.08
@export var outer_ring_ratio: float = 0.85

var _pointer_index: int = -1
var _pressed: bool = false
var _value: Vector2 = Vector2.ZERO
var _base_color: Color = Color(0.12, 0.12, 0.14, 0.45)
var _ring_color: Color = Color(0.75, 0.78, 0.82, 0.35)
var _knob_color: Color = Color(0.86, 0.88, 0.92, 0.72)
var _active_knob_color: Color = Color(0.62, 0.84, 1.0, 0.85)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(radius * 2.2, radius * 2.2)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	queue_redraw()

func _draw() -> void:
	var center: Vector2 = size * 0.5
	draw_circle(center, radius, _base_color)
	draw_arc(center, radius, 0.0, TAU, 64, _ring_color, 2.0, true)
	draw_arc(center, radius * outer_ring_ratio, 0.0, TAU, 48, Color(0.9, 0.9, 0.95, 0.12), 1.5, true)
	var knob_pos: Vector2 = center + _value * radius
	var color: Color = _active_knob_color if _pressed else _knob_color
	draw_circle(knob_pos, knob_radius, color)
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 1.5, true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _pointer_index == -1 and _is_inside(event.position):
			_pointer_index = event.index
			_set_pressed(true)
			_update_from_local(event.position)
			accept_event()
	else:
		if event.index == _pointer_index:
			_pointer_index = -1
			_reset()
			accept_event()

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		if _pointer_index == -1 and _is_inside(event.position):
			_pointer_index = 1000
			_set_pressed(true)
			_update_from_local(event.position)
			accept_event()
	else:
		if _pointer_index == 1000:
			_pointer_index = -1
			_reset()
			accept_event()

func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if _pointer_index == -1:
		return
	if _pointer_index == 1000:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_pointer_index = -1
			_reset()
			return
		_update_from_local(event.position)
		accept_event()

func _input(event: InputEvent) -> void:
	# Catch drags that move outside the control while pointer is active.
	if _pointer_index == -1:
		return
	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _pointer_index:
			_update_from_global(drag.position)
	elif event is InputEventMouseMotion and _pointer_index == 1000:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_update_from_global(motion.global_position)

func _is_inside(local_pos: Vector2) -> bool:
	return local_pos.distance_to(size * 0.5) <= radius * 1.25

func _update_from_local(local_pos: Vector2) -> void:
	var center: Vector2 = size * 0.5
	var delta: Vector2 = local_pos - center
	var max_len: float = maxf(radius, 1.0)
	var normalized: Vector2 = delta / max_len
	if normalized.length() > 1.0:
		normalized = normalized.normalized()
	if normalized.length() < deadzone:
		_value = Vector2.ZERO
	else:
		_value = normalized
	var outer_pressed: bool = _value.length() >= outer_ring_ratio
	vector_changed.emit(_value)
	outer_ring_pressed.emit(outer_pressed)
	queue_redraw()

func _update_from_global(global_pos: Vector2) -> void:
	var local_pos: Vector2 = global_pos - global_position
	_update_from_local(local_pos)

func _set_pressed(is_pressed: bool) -> void:
	if _pressed == is_pressed:
		return
	_pressed = is_pressed
	pressed_changed.emit(_pressed)
	queue_redraw()

func _reset() -> void:
	_value = Vector2.ZERO
	_set_pressed(false)
	vector_changed.emit(Vector2.ZERO)
	outer_ring_pressed.emit(false)
	queue_redraw()

func set_visible_by_mobile(visible_mobile: bool) -> void:
	visible = visible_mobile
	set_process_input(visible_mobile)
	if not visible_mobile:
		_pointer_index = -1
		_reset()

func get_value() -> Vector2:
	return _value
