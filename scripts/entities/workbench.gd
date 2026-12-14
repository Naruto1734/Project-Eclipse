class_name Workbench
extends Area3D

const GROUP_INTERACTABLE := "interactable"

var _shape: CollisionShape3D


func _ready() -> void:
	add_to_group(GROUP_INTERACTABLE)
	monitoring = true
	monitorable = true
	collision_layer = 8
	collision_mask = 2
	_build_visual()


func get_prompt(_player: Node) -> String:
	return "Open workbench"


func interact(_player: Node) -> void:
	AudioManager.play_2d("ui_tap")
	var tree := get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group("hud"):
			if node.has_method("open_menu"):
				node.call("open_menu", 1)
				return
	EventBus.notification.emit("Workbench menu unavailable")


func upgrade_player_weapon() -> bool:
	var weapon_id := str(GameState.equipped_weapon)
	if weapon_id.is_empty() or typeof(GameState.equipped_weapon) != TYPE_STRING:
		weapon_id = "pistol"
	var upgrades: Dictionary = {}
	if GameState.weapon_upgrades is Dictionary:
		upgrades = GameState.weapon_upgrades as Dictionary
	var current_level := int(upgrades.get(weapon_id, 0))
	if current_level >= 5:
		_play_error("Weapon already at maximum level")
		return false
	var credits_cost := 120 + current_level * 80
	var scrap_cost := 8 + current_level * 4
	if not _pay(credits_cost, scrap_cost):
		return false
	upgrades[weapon_id] = current_level + 1
	GameState.weapon_upgrades = upgrades
	AudioManager.play_2d("ui_upgrade")
	EventBus.notification.emit("%s upgraded to level %d" % [weapon_id.capitalize(), current_level + 1])
	EventBus.inventory_changed.emit()
	EventBus.save_requested.emit()
	return true


func upgrade_gear() -> bool:
	var gear: Dictionary = {}
	if GameState.player_gear is Dictionary:
		gear = GameState.player_gear as Dictionary
	var current_level := int(gear.get("upgrade_level", 0))
	if current_level >= 5:
		_play_error("Gear already at maximum level")
		return false
	var credits_cost := 90 + current_level * 60
	var scrap_cost := 6 + current_level * 3
	if not _pay(credits_cost, scrap_cost):
		return false
	gear["upgrade_level"] = current_level + 1
	GameState.player_gear = gear
	AudioManager.play_2d("ui_upgrade")
	EventBus.notification.emit("Gear upgraded to level %d" % (current_level + 1))
	EventBus.inventory_changed.emit()
	EventBus.save_requested.emit()
	return true


func _pay(credits_cost: int, scrap_cost: int) -> bool:
	var available_credits := 0
	if GameState.currency is Dictionary:
		available_credits = int((GameState.currency as Dictionary).get("credits", 0))
	if available_credits < credits_cost or not GameState.has_item("scrap", scrap_cost):
		_play_error("Insufficient credits or scrap")
		return false
	GameState.spend_currency("credits", credits_cost)
	GameState.remove_item("scrap", scrap_cost)
	return true


func _play_error(message: String) -> void:
	AudioManager.play_2d("ui_error")
	EventBus.notification.emit(message)


func _build_visual() -> void:
	var metal := WorldBuilder.make_material(Color(0.28, 0.28, 0.3), 0.65, 0.42)
	var rust := WorldBuilder.make_material(Color(0.24, 0.15, 0.09), 0.2, 0.82)

	var table_top := MeshInstance3D.new()
	table_top.name = "TableTop"
	var top_cube := BoxMesh.new()
	top_cube.size = Vector3(2.2, 0.16, 1.1)
	table_top.mesh = top_cube
	table_top.material_override = rust
	table_top.position = Vector3(0.0, 0.95, 0.0)
	add_child(table_top)

	for leg_index in range(4):
		var leg := MeshInstance3D.new()
		leg.name = "Leg%d" % leg_index
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.14, 0.9, 0.14)
		leg.mesh = leg_mesh
		leg.material_override = metal
		var x := -0.9 if leg_index % 2 == 0 else 0.9
		var z := -0.4 if leg_index < 2 else 0.4
		leg.position = Vector3(x, 0.45, z)
		add_child(leg)

	var anvil := MeshInstance3D.new()
	anvil.name = "Anvil"
	var anvil_mesh := BoxMesh.new()
	anvil_mesh.size = Vector3(0.8, 0.32, 0.45)
	anvil.mesh = anvil_mesh
	anvil.material_override = metal
	anvil.position = Vector3(0.0, 1.2, 0.0)
	add_child(anvil)

	_shape = CollisionShape3D.new()
	_shape.name = "DetectionShape"
	var shape_box := BoxShape3D.new()
	shape_box.size = Vector3(2.4, 1.4, 1.3)
	_shape.shape = shape_box
	_shape.position = Vector3(0.0, 0.7, 0.0)
	add_child(_shape)
