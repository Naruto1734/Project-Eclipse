class_name LootContainer
extends Area3D

const GROUP_INTERACTABLE := "interactable"

var kind := "locker"
var loot: Array[Dictionary] = []
var opened := false

var _unique_id := ""
var _ready_done := false
var _body_mesh: MeshInstance3D
var _lid_pivot: Node3D
var _lid_mesh: MeshInstance3D
var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLE)
	monitoring = true
	monitorable = true
	collision_layer = 8
	collision_mask = 2
	_build_visual()
	_ready_done = true
	_apply_configure(kind, loot, _unique_id)


func configure(kind_value: String, loot_data: Array = [], unique_id_value: String = "") -> void:
	kind = kind_value if not kind_value.is_empty() else "locker"
	loot = _copy_loot(loot_data)
	_unique_id = unique_id_value
	if _ready_done:
		_apply_configure(kind, loot, _unique_id)


func get_prompt(_player: Node) -> String:
	if opened:
		return "Empty %s" % kind
	return "Loot %s" % kind


func interact(_player: Node) -> void:
	if opened:
		EventBus.notification.emit("The %s is already empty" % kind)
		return

	opened = true
	var flag_key := _flag_key()
	if not flag_key.is_empty():
		GameState.set_flag(flag_key, true)

	_grant_loot()
	_play_open_cue()
	_animate_lid()
	EventBus.notification.emit("Looted %s" % kind)
	EventBus.inventory_changed.emit()
	EventBus.save_requested.emit()


func _apply_configure(kind_value: String, loot_data: Array[Dictionary], unique_id_value: String) -> void:
	kind = kind_value
	loot = loot_data
	_unique_id = unique_id_value
	opened = not _flag_key().is_empty() and GameState.get_flag(_flag_key(), false)
	_rebuild_visual()
	if _lid_pivot != null:
		_lid_pivot.rotation.x = -1.45 if opened else 0.0


func _copy_loot(loot_data: Array) -> Array[Dictionary]:
	var copied: Array[Dictionary] = []
	for entry in loot_data:
		if entry is Dictionary:
			copied.append(entry as Dictionary)
	return copied


func _flag_key() -> String:
	return "looted_" + _unique_id if not _unique_id.is_empty() else ""


func _build_visual() -> void:
	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	add_child(_body_mesh)

	_lid_pivot = Node3D.new()
	_lid_pivot.name = "LidPivot"
	add_child(_lid_pivot)

	_lid_mesh = MeshInstance3D.new()
	_lid_mesh.name = "LidMesh"
	_lid_pivot.add_child(_lid_mesh)

	_shape = CollisionShape3D.new()
	_shape.name = "DetectionShape"
	var box := BoxShape3D.new()
	_shape.shape = box
	add_child(_shape)


func _rebuild_visual() -> void:
	if _body_mesh == null or _lid_pivot == null or _lid_mesh == null or _shape == null:
		return
	var size := _size_for_kind(kind)
	var body_color := _color_for_kind(kind)
	var body_mat := WorldBuilder.make_material(body_color, 0.25 if kind == "chest_metal" else 0.0, 0.72)
	_body_mesh.material_override = body_mat
	var body_cube := BoxMesh.new()
	body_cube.size = size
	_body_mesh.mesh = body_cube
	_body_mesh.position = Vector3.ZERO

	var lid_cube := BoxMesh.new()
	lid_cube.size = Vector3(size.x * 1.02, 0.09, size.z * 1.02)
	_lid_mesh.mesh = lid_cube
	_lid_mesh.material_override = WorldBuilder.make_material(body_color.lightened(0.1), 0.2, 0.65)
	_lid_pivot.position = Vector3(0.0, size.y * 0.5, -size.z * 0.5)
	_lid_mesh.position = Vector3(0.0, 0.04, size.z * 0.5)

	var detection_box := BoxShape3D.new()
	detection_box.size = size + Vector3(0.3, 0.3, 0.3)
	_shape.shape = detection_box


func _size_for_kind(container_kind: String) -> Vector3:
	match container_kind:
		"chest_wood":
			return Vector3(1.15, 0.58, 0.78)
		"chest_metal":
			return Vector3(1.2, 0.64, 0.82)
		"crate":
			return Vector3(1.0, 0.92, 1.0)
		_:
			return Vector3(0.95, 1.95, 0.62)


func _color_for_kind(container_kind: String) -> Color:
	match container_kind:
		"chest_wood":
			return Color(0.32, 0.19, 0.10)
		"chest_metal":
			return Color(0.25, 0.28, 0.30)
		"crate":
			return Color(0.38, 0.27, 0.15)
		_:
			return Color(0.16, 0.22, 0.20)


func _grant_loot() -> void:
	for entry in loot:
		var item_id := str(entry.get("item_id", entry.get("id", "")))
		if item_id.is_empty():
			continue
		var amount := maxi(int(entry.get("amount", 1)), 1)
		GameState.add_item(item_id, amount)


func _play_open_cue() -> void:
	match kind:
		"locker":
			AudioManager.play("locker_creak", global_position)
			AudioManager.play("locker_latch", global_position)
		"chest_metal":
			AudioManager.play("chest_metal_pop", global_position)
		"chest_wood", "crate":
			AudioManager.play("chest_wood_pop", global_position)
		_:
			AudioManager.play("locker_creak", global_position)


func _animate_lid() -> void:
	if _lid_pivot == null:
		return
	var tween := create_tween()
	tween.tween_property(_lid_pivot, "rotation:x", -1.45, 0.45)
