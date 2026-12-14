class_name Door
extends Node3D

const GROUP_INTERACTABLE := "interactable"
const LAYER_WORLD := 1

var opened := false
var locked_flag := ""

var _door_size := Vector3(1.4, 2.6, 0.16)
var _door_color := Color(0.23, 0.27, 0.29)
var _ready_done := false
var _configure_called := false
var _door_mesh: MeshInstance3D
var _blocker: StaticBody3D
var _blocker_shape: CollisionShape3D
var _detection: Area3D


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLE)
	_build_pivot()
	_ready_done = true
	if _configure_called:
		_apply_configure()


func configure(size_value: Vector3, color_value: Color, locked_flag_value: String = "") -> void:
	_door_size = size_value
	_door_color = color_value
	locked_flag = locked_flag_value
	_configure_called = true
	if _ready_done:
		_apply_configure()


func get_prompt(_player: Node) -> String:
	if not locked_flag.is_empty() and not GameState.get_flag(locked_flag, false):
		return "Locked door"
	if opened:
		return "Close door"
	return "Open door"


func interact(_player: Node) -> void:
	open(not opened)


func open(value: bool) -> bool:
	if not locked_flag.is_empty() and not GameState.get_flag(locked_flag, false) and value:
		AudioManager.play_2d("ui_error")
		EventBus.notification.emit("Door locked: %s" % locked_flag)
		return false
	if opened == value:
		return true

	opened = value
	var target_rotation := deg_to_rad(-95.0) if opened else 0.0
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", target_rotation, 0.7)
	if opened:
		AudioManager.play("door_groan", global_position)
	else:
		AudioManager.play("door_slam", global_position)

	if _blocker != null:
		_blocker.collision_layer = 0 if opened else LAYER_WORLD
		_blocker.collision_mask = 0 if opened else 2
	return true


func _apply_configure() -> void:
	_configure_called = false
	_rebuild_visual()


func _build_pivot() -> void:
	_door_mesh = MeshInstance3D.new()
	_door_mesh.name = "DoorMesh"
	add_child(_door_mesh)

	_blocker = StaticBody3D.new()
	_blocker.name = "Blocker"
	_blocker.collision_layer = LAYER_WORLD
	_blocker.collision_mask = 2
	add_child(_blocker)

	_blocker_shape = CollisionShape3D.new()
	_blocker_shape.name = "BlockerShape"
	_blocker.add_child(_blocker_shape)

	_detection = Area3D.new()
	_detection.name = "Detection"
	_detection.monitoring = false
	_detection.monitorable = true
	_detection.collision_layer = 8
	add_child(_detection)
	var detection_shape := CollisionShape3D.new()
	detection_shape.name = "DetectionShape"
	var detection_box := BoxShape3D.new()
	detection_box.size = _door_size + Vector3(0.4, 0.4, 0.4)
	detection_shape.shape = detection_box
	detection_shape.position = Vector3(_door_size.x * 0.5, _door_size.y * 0.5, 0.0)
	_detection.add_child(detection_shape)

	_rebuild_visual()


func _rebuild_visual() -> void:
	if _door_mesh == null or _blocker_shape == null or _detection == null:
		return
	var door_cube := BoxMesh.new()
	door_cube.size = _door_size
	_door_mesh.mesh = door_cube
	_door_mesh.material_override = WorldBuilder.make_material(_door_color, 0.55, 0.5)
	_door_mesh.position = Vector3(_door_size.x * 0.5, _door_size.y * 0.5, 0.0)

	var block_box := BoxShape3D.new()
	block_box.size = _door_size
	_blocker_shape.shape = block_box
	_blocker_shape.position = Vector3(_door_size.x * 0.5, _door_size.y * 0.5, 0.0)

	var detection_shape := _detection.get_node_or_null("DetectionShape")
	if detection_shape is CollisionShape3D:
		var detection_box := BoxShape3D.new()
		detection_box.size = _door_size + Vector3(0.4, 0.4, 0.4)
		(detection_shape as CollisionShape3D).shape = detection_box
		(detection_shape as CollisionShape3D).position = Vector3(_door_size.x * 0.5, _door_size.y * 0.5, 0.0)
