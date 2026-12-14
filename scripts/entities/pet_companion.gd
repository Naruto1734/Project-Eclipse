class_name PetCompanion
extends CharacterBody3D

const GROUP_PET := "pet"
const GROUP_HURTBOX := "hurtbox"
const GROUP_ABERRANT := "aberrant"
const GROUP_PLAYER := "player"

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4

const COMMANDS := ["Follow", "Attack", "Guard"]

var pet_ai: PetAI
var health_component: HealthComponent

var _player: Node3D = null
var _pending_player: Node3D = null
var _ready_done := false
var _command := "Follow"
var _attack_cooldown := 0.0
var _body_mesh: MeshInstance3D
var _head_mesh: MeshInstance3D
var _max_health := 45.0
var _current_health := 45.0


func _ready() -> void:
	add_to_group(GROUP_PET)
	add_to_group(GROUP_HURTBOX)
	set_meta("chitin", true)
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD | LAYER_PLAYER

	_build_body()
	_build_components()
	_connect_signals()

	_ready_done = true
	if _pending_player != null:
		setup(_pending_player)


func setup(player: Node3D) -> void:
	_pending_player = player
	if not _ready_done:
		return
	_player = player
	if pet_ai != null:
		pet_ai.setup(self, player)
	var state_command := _command_from_state()
	set_command(state_command)
	AudioManager.play("pet_follow_ack", global_position)


func cycle_command() -> String:
	var index := COMMANDS.find(_command)
	var next_command: String = "Follow"
	if index >= 0:
		next_command = String(COMMANDS[(index + 1) % COMMANDS.size()])
	else:
		next_command = String(COMMANDS[0])
	set_command(next_command)
	if GameState.pet is Dictionary:
		GameState.pet["command"] = next_command
	EventBus.pet_command_changed.emit(next_command)
	_play_ack(next_command)
	return next_command


func set_command(next_command: String) -> void:
	_command = next_command if COMMANDS.has(next_command) else "Follow"
	if pet_ai != null:
		pet_ai.set_command(_command)
	if GameState.pet is Dictionary:
		GameState.pet["command"] = _command


func attack() -> bool:
	if _attack_cooldown > 0.0:
		return false
	var target := _find_target(5.5)
	if target == null:
		return false
	_attack_cooldown = 1.2
	AudioManager.play("pet_attack", global_position)
	if target.has_method("take_damage"):
		target.call("take_damage", 14.0, self, false)
	return true


func take_damage(amount: float, source: Node = null, weakpoint: bool = false) -> bool:
	return health_component.take_damage(amount, source, weakpoint)


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if pet_ai == null or not is_instance_valid(pet_ai):
		_fallback_physics(delta)
		return

	var active_command := str(pet_ai.get("command"))
	var target := _find_target(5.0)
	if target == null:
		return
	var distance := global_position.distance_to(target.global_position)
	if active_command == "Attack" and distance < 1.8:
		attack()
	elif active_command == "Guard" and distance < 4.0 and distance < 1.6:
		attack()


func _fallback_physics(delta: float) -> void:
	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 22.0))
	if not is_on_floor():
		velocity.y -= gravity * delta
	var target := _find_target(5.0)
	if _command == "Attack" and target != null:
		_move_toward(target.global_position, delta, 5.4)
		if global_position.distance_to(target.global_position) < 1.6:
			attack()
	elif _command == "Guard" and target != null and global_position.distance_to(target.global_position) < 4.0:
		_move_toward(target.global_position, delta, 4.6)
		if global_position.distance_to(target.global_position) < 1.5:
			attack()
	elif _player != null:
		var distance := global_position.distance_to(_player.global_position)
		if distance > 2.2:
			_move_toward(_player.global_position, delta, 5.0)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()


func _move_toward(target_position: Vector3, delta: float, speed: float) -> void:
	var to_target := target_position - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.01:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dir := to_target.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 8.0, 0.0, 1.0))


func _find_target(radius: float) -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	var best: Node3D = null
	var best_distance := radius
	for node in tree.get_nodes_in_group(GROUP_ABERRANT):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		if node.has_method("is_tamed") and bool(node.call("is_tamed")):
			continue
		var distance := global_position.distance_to((node as Node3D).global_position)
		if distance < best_distance:
			best_distance = distance
			best = node as Node3D
	return best


func _command_from_state() -> String:
	var pet: Variant = GameState.pet
	if pet is Dictionary:
		var command: Variant = (pet as Dictionary).get("command", "Follow")
		return str(command)
	return "Follow"


func _play_ack(command: String) -> void:
	match command:
		"Attack":
			AudioManager.play("pet_attack_ack", global_position)
		"Guard":
			AudioManager.play("pet_guard_ack", global_position)
		_:
			AudioManager.play("pet_follow_ack", global_position)


func _build_body() -> void:
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 0.85
	collision.shape = shape
	collision.position = Vector3(0.0, 0.43, 0.0)
	add_child(collision)

	var chitin_mat := WorldBuilder.make_material(Color(0.14, 0.1, 0.2), 0.1, 0.62, Color(0.05, 0.01, 0.08))
	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	var body_cube := BoxMesh.new()
	body_cube.size = Vector3(0.5, 0.45, 0.72)
	_body_mesh.mesh = body_cube
	_body_mesh.material_override = chitin_mat
	_body_mesh.position = Vector3(0.0, 0.48, 0.0)
	add_child(_body_mesh)

	_head_mesh = MeshInstance3D.new()
	_head_mesh.name = "HeadMesh"
	var head_sphere := SphereMesh.new()
	head_sphere.radius = 0.2
	head_sphere.height = 0.36
	_head_mesh.mesh = head_sphere
	_head_mesh.material_override = chitin_mat
	_head_mesh.position = Vector3(0.0, 0.62, -0.42)
	_head_mesh.set_meta("weakpoint", true)
	add_child(_head_mesh)

	var eye_mat := WorldBuilder.make_material(Color(0.16, 0.03, 0.24), 0.0, 0.3, Color(0.9, 0.2, 1.0))
	for eye_index in range(2):
		var eye := MeshInstance3D.new()
		eye.name = "Eye%d" % eye_index
		var sphere := SphereMesh.new()
		sphere.radius = 0.045
		sphere.height = 0.09
		eye.mesh = sphere
		eye.material_override = eye_mat
		var side := -0.09 if eye_index == 0 else 0.09
		eye.position = Vector3(side, 0.67, -0.57)
		add_child(eye)


func _build_components() -> void:
	health_component = HealthComponent.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(_max_health)

	pet_ai = PetAI.new()
	pet_ai.name = "PetAI"
	add_child(pet_ai)


func _connect_signals() -> void:
	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)


func _on_health_changed(current: float, _maximum: float) -> void:
	_current_health = current


func _on_damaged(_amount: float, _source: Node) -> void:
	AudioManager.play("pet_hurt", global_position)


func _on_died(_source: Node) -> void:
	AudioManager.play("pet_hurt", global_position)
	EventBus.notification.emit("Companion has fallen")
	if GameState.pet is Dictionary:
		GameState.pet["owned"] = false
		GameState.pet["id"] = ""
		GameState.pet["command"] = "Follow"
	EventBus.save_requested.emit()
	queue_free()
