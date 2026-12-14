class_name ZoneGate
extends Area3D

const GROUP_INTERACTABLE := "interactable"

var target_zone := ""
var spawn_tag := ""
var locked_flag := ""
var required_item := ""

var _ready_done := false
var _pending_configure := false
var _barrier_mesh: MeshInstance3D
var _left_pillar: MeshInstance3D
var _right_pillar: MeshInstance3D
var _top_beam: MeshInstance3D
var _shape: CollisionShape3D
var _visual_timer := 0.0
var _unlocked_material: StandardMaterial3D
var _locked_material: StandardMaterial3D


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLE)
	monitoring = true
	monitorable = true
	collision_layer = 8
	collision_mask = 2
	_build_visual()
	_ready_done = true
	if _pending_configure:
		_apply_configure()


func configure(target_zone_value: String, spawn_tag_value: String, locked_flag_value: String = "", required_item_value: String = "") -> void:
	target_zone = target_zone_value
	spawn_tag = spawn_tag_value
	locked_flag = locked_flag_value
	required_item = required_item_value
	if _ready_done:
		_apply_configure()
	else:
		_pending_configure = true


func get_prompt(_player: Node) -> String:
	if target_zone.is_empty():
		return "Gate not configured"
	if not locked_flag.is_empty() and not GameState.get_flag(locked_flag, false):
		return "Locked: %s" % locked_flag
	if not required_item.is_empty() and not GameState.has_item(required_item, 1):
		return "Locked: %s required" % required_item
	return "Enter %s" % target_zone


func interact(_player: Node) -> void:
	if target_zone.is_empty():
		EventBus.notification.emit("This gate has no destination")
		return

	if not locked_flag.is_empty() and not GameState.get_flag(locked_flag, false):
		EventBus.notification.emit("Gate locked: %s" % locked_flag)
		AudioManager.play_2d("ui_error")
		return
	if not required_item.is_empty() and not GameState.has_item(required_item, 1):
		EventBus.notification.emit("%s required" % required_item)
		AudioManager.play_2d("ui_error")
		return

	var unlock_flag := "zone_gate_" + target_zone + "_unlocked"
	GameState.set_flag(unlock_flag, true)
	if not required_item.is_empty():
		AudioManager.play("keycard_unlock", global_position)
	AudioManager.play("gate_unlock", global_position)
	AudioManager.play("zone_transition", global_position)
	EventBus.save_requested.emit()
	ZoneRouter.goto_zone(target_zone, spawn_tag)


func _apply_configure() -> void:
	_pending_configure = false
	_refresh_visual()


func _build_visual() -> void:
	var metal := WorldBuilder.make_material(Color(0.24, 0.27, 0.29), 0.6, 0.45)
	_unlocked_material = WorldBuilder.make_material(Color(0.1, 0.55, 0.25), 0.1, 0.5, Color(0.05, 0.4, 0.12))
	_locked_material = WorldBuilder.make_material(Color(0.6, 0.1, 0.08), 0.1, 0.5, Color(0.45, 0.04, 0.02))

	_left_pillar = MeshInstance3D.new()
	_left_pillar.name = "LeftPillar"
	var left_cube := BoxMesh.new()
	left_cube.size = Vector3(0.45, 3.4, 0.55)
	_left_pillar.mesh = left_cube
	_left_pillar.material_override = metal
	_left_pillar.position = Vector3(-1.7, 1.7, 0.0)
	add_child(_left_pillar)

	_right_pillar = MeshInstance3D.new()
	_right_pillar.name = "RightPillar"
	var right_cube := BoxMesh.new()
	right_cube.size = Vector3(0.45, 3.4, 0.55)
	_right_pillar.mesh = right_cube
	_right_pillar.material_override = metal
	_right_pillar.position = Vector3(1.7, 1.7, 0.0)
	add_child(_right_pillar)

	_top_beam = MeshInstance3D.new()
	_top_beam.name = "TopBeam"
	var beam_cube := BoxMesh.new()
	beam_cube.size = Vector3(3.9, 0.5, 0.6)
	_top_beam.mesh = beam_cube
	_top_beam.material_override = metal
	_top_beam.position = Vector3(0.0, 3.35, 0.0)
	add_child(_top_beam)

	_barrier_mesh = MeshInstance3D.new()
	_barrier_mesh.name = "Barrier"
	var barrier_cube := BoxMesh.new()
	barrier_cube.size = Vector3(2.95, 2.9, 0.12)
	_barrier_mesh.mesh = barrier_cube
	_barrier_mesh.position = Vector3(0.0, 1.5, 0.0)
	add_child(_barrier_mesh)

	_shape = CollisionShape3D.new()
	_shape.name = "DetectionShape"
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.5, 1.2)
	_shape.shape = box
	_shape.position = Vector3(0.0, 1.7, 0.0)
	add_child(_shape)

	_refresh_visual()


func _process(delta: float) -> void:
	_visual_timer -= delta
	if _visual_timer <= 0.0:
		_visual_timer = 0.5
		_refresh_visual()


func _refresh_visual() -> void:
	if _barrier_mesh == null:
		return
	var unlocked := true
	if not locked_flag.is_empty():
		unlocked = GameState.get_flag(locked_flag, false)
	if not required_item.is_empty() and not GameState.has_item(required_item, 1):
		unlocked = false
	_barrier_mesh.material_override = _unlocked_material if unlocked else _locked_material
