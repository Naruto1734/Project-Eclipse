extends Node

const ACTIONS: Array[String] = [
	"move_left",
	"move_right",
	"move_forward",
	"move_back",
	"sprint",
	"dodge",
	"jump",
	"crouch",
	"aim",
	"fire",
	"reload",
	"weapon_1",
	"weapon_2",
	"weapon_3",
	"weapon_4",
	"weapon_5",
	"weapon_cycle",
	"interact",
	"medkit",
	"drink",
	"tame",
	"command",
	"menu",
	"pause",
]

var move_vector: Vector2 = Vector2.ZERO
var aim_vector: Vector2 = Vector2.ZERO
var aim_screen_position: Vector2 = Vector2.ZERO
var look_delta: Vector2 = Vector2.ZERO
var aiming: bool = false
var firing: bool = false
var touch_enabled: bool = false

var _move_stick: Vector2 = Vector2.ZERO
var _aim_stick: Vector2 = Vector2.ZERO
var _look_delta_accum: Vector2 = Vector2.ZERO
var sprint_override: bool = false
var _pressed_actions: Dictionary = {}

func _ready() -> void:
	_ensure_actions()
	touch_enabled = OS.has_feature("mobile")

func _process(_delta: float) -> void:
	_ensure_actions()
	move_vector = _compute_move_vector()
	aim_vector = _compute_aim_vector()
	look_delta = _look_delta_accum
	_look_delta_accum = Vector2.ZERO

func set_move_stick(value: Vector2) -> void:
	_move_stick = _clamp_stick(value)
	move_vector = _compute_move_vector()

func set_aim_stick(value: Vector2) -> void:
	_aim_stick = _clamp_stick(value)
	aim_vector = _compute_aim_vector()

func add_look_delta(delta: Vector2) -> void:
	_look_delta_accum += delta

func set_aiming(value: bool) -> void:
	aiming = value

func set_firing(value: bool) -> void:
	firing = value

func set_aim_screen_position(value: Vector2) -> void:
	aim_screen_position = value

func set_sprint_override(value: bool) -> void:
	sprint_override = value

func press_action(action: String) -> void:
	_ensure_action(action)
	_pressed_actions[action] = true
	Input.action_press(action)

func release_action(action: String) -> void:
	_ensure_action(action)
	_pressed_actions[action] = false
	Input.action_release(action)

func tap_action(action: String) -> void:
	_ensure_action(action)
	press_action(action)
	await get_tree().process_frame
	release_action(action)

func is_action_pressed(action: String) -> bool:
	if action == "sprint" and sprint_override:
		return true
	_ensure_action(action)
	return Input.is_action_pressed(action)

func get_move_vector() -> Vector2:
	return move_vector

func get_aim_vector() -> Vector2:
	return aim_vector

func reset_touch() -> void:
	_move_stick = Vector2.ZERO
	_aim_stick = Vector2.ZERO
	aim_screen_position = Vector2.ZERO
	aiming = false
	firing = false
	sprint_override = false
	for action_name in _pressed_actions.keys():
		if bool(_pressed_actions.get(action_name, false)):
			Input.action_release(str(action_name))
	_pressed_actions.clear()
	move_vector = Vector2.ZERO
	aim_vector = Vector2.ZERO

func _compute_move_vector() -> Vector2:
	var keyboard_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var combined: Vector2 = _move_stick
	if combined.length_squared() < 0.0001:
		combined = keyboard_vector
	elif keyboard_vector.length_squared() > 0.0001:
		combined = (combined + keyboard_vector).limit_length(1.0)
	return combined

func _compute_aim_vector() -> Vector2:
	var keyboard_aim: Vector2 = Vector2.ZERO
	# Aim has no directional keyboard actions by default; mouse aim is handled by game code.
	# We keep keyboard fallback as zero and combine with virtual stick.
	var combined: Vector2 = _aim_stick
	if combined.length_squared() < 0.0001:
		combined = keyboard_aim
	return combined.limit_length(1.0)

func _ensure_actions() -> void:
	for action_name in ACTIONS:
		_ensure_action(action_name)

func _ensure_action(action_name: String) -> void:
	if action_name == "":
		return
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)

func _clamp_stick(value: Vector2) -> Vector2:
	if value.length() > 1.0:
		return value.normalized()
	return value
