class_name Pickup
extends Area3D

const GROUP_INTERACTABLE := "interactable"

var item_id := "scrap"
var amount := 1
var unique_id := ""

var _ready_done := false
var _configure_called := false
var _consumed := false
var _visual: MeshInstance3D
var _shape: CollisionShape3D
var _bob_time := 0.0
var _base_y := 0.0


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLE)
	monitoring = true
	monitorable = true
	collision_layer = 8
	collision_mask = 2
	_build_visual()
	_base_y = 0.0
	_ready_done = true
	if _configure_called:
		_apply_configure()


func configure(item_id_value: String, amount_value: int = 1, unique_id_value: String = "") -> void:
	item_id = item_id_value if not item_id_value.is_empty() else "scrap"
	amount = maxi(amount_value, 1)
	unique_id = unique_id_value
	_configure_called = true
	if _ready_done:
		_apply_configure()


func get_prompt(_player: Node) -> String:
	var display_name := item_id
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data.is_empty():
		display_name = str(item_data.get("name", item_id))
	if amount > 1:
		return "Pick up %s x%d" % [display_name, amount]
	return "Pick up %s" % display_name


func interact(_player: Node) -> void:
	if _consumed or not is_inside_tree():
		return
	_consumed = true
	var flag_key := _flag_key()
	if not flag_key.is_empty():
		GameState.set_flag(flag_key, true)
	GameState.add_item(item_id, amount)
	AudioManager.play(_cue_for_item(item_id), global_position)
	EventBus.inventory_changed.emit()
	EventBus.save_requested.emit()
	EventBus.interact_prompt_changed.emit("")
	queue_free()


func _apply_configure() -> void:
	var flag_key := _flag_key()
	if not flag_key.is_empty() and GameState.get_flag(flag_key, false):
		_consumed = true
		queue_free()
		return
	_update_visual()


func _flag_key() -> String:
	return "picked_" + unique_id if not unique_id.is_empty() else ""


func _build_visual() -> void:
	_visual = MeshInstance3D.new()
	_visual.name = "ItemMesh"
	add_child(_visual)

	_shape = CollisionShape3D.new()
	_shape.name = "DetectionShape"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.48
	_shape.shape = sphere
	add_child(_shape)


func _update_visual() -> void:
	if _visual == null:
		return
	var item_data := ItemDatabase.get_item(item_id)
	var category := str(item_data.get("category", ""))
	var color := _color_for_item(item_id, category)
	var material := WorldBuilder.make_material(color, 0.15, 0.45, color * 0.25)

	if item_id == "scrap" or category == "material":
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		_visual.mesh = sphere
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.34, 0.42, 0.28)
		_visual.mesh = box
	_visual.material_override = material


func _color_for_item(id: String, category: String) -> Color:
	if id.contains("medkit") or id == "bandage":
		return Color(0.85, 0.12, 0.1)
	if id.contains("drink") or id == "water":
		return Color(0.15, 0.55, 0.8)
	if id == "neural_collar":
		return Color(0.65, 0.25, 0.9)
	if id.begins_with("ammo") or category == "ammo":
		return Color(0.85, 0.68, 0.18)
	return Color(0.55, 0.58, 0.6)


func _cue_for_item(id: String) -> String:
	if id.contains("medkit") or id == "bandage":
		return "pickup_medkit"
	if id.contains("drink") or id == "water":
		return "pickup_drink"
	if id == "neural_collar":
		return "tamer_lock"
	return "pickup_ammo"


func _process(delta: float) -> void:
	if _visual == null or _consumed:
		return
	_bob_time += delta
	_visual.rotation.y += delta * 1.8
	_visual.position.y = _base_y + sin(_bob_time * 2.4) * 0.08
