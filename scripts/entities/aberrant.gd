class_name Aberrant
extends CharacterBody3D

enum State { ROAM, CHASE, ATTACK, WEAKENED, TAMED, DEAD }

const GROUP_ABERRANT := "aberrant"
const GROUP_WEAKENED := "weakened"
const GROUP_PET := "pet"
const GROUP_HURTBOX := "hurtbox"
const GROUP_PLAYER := "player"

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4

var aberrant_id := "ash_pup"
var state: int = State.ROAM

var health_component: HealthComponent
var stats_component: StatsComponent
var weaken_timer: Timer

var _body_mesh: MeshInstance3D
var _head_mesh: MeshInstance3D
var _eye_left: MeshInstance3D
var _eye_right: MeshInstance3D

var _ready_done := false
var _pending_weakened := false
var _weakened := false
var _tamed := false
var _dead := false

var _spawn_position := Vector3.ZERO
var _roam_target := Vector3.ZERO
var _roam_timer := 0.0
var _attack_cooldown := 0.0
var _skitter_cooldown := 0.0
var _breath_cooldown := 2.0
var _growl_cooldown := 0.0
var _base_speed := 4.2
var _speed_multiplier := 1.0
var _player: Node3D = null
var _max_health := 60.0
var _current_health := 60.0


func _ready() -> void:
	add_to_group(GROUP_ABERRANT)
	add_to_group(GROUP_HURTBOX)
	set_meta("chitin", true)
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD | LAYER_PLAYER

	_build_body()
	_build_components()
	_build_timer()
	_connect_signals()

	_ready_done = true
	_apply_setup(aberrant_id, _pending_weakened)


func setup(aberrant_id_value: String, weakened: bool = false) -> void:
	aberrant_id = aberrant_id_value if not aberrant_id_value.is_empty() else "ash_pup"
	_pending_weakened = weakened
	if _ready_done:
		_apply_setup(aberrant_id, weakened)


func is_weakened() -> bool:
	return _weakened


func is_tamed() -> bool:
	return _tamed


func take_damage(amount: float, source: Node = null, weakpoint: bool = false) -> bool:
	if _dead or _tamed:
		return false
	return health_component.take_damage(amount, source, weakpoint)


func weaken(seconds: float = 8.0) -> void:
	if _dead or _tamed:
		return
	_weakened = true
	_speed_multiplier = 0.35
	state = State.WEAKENED
	if not is_in_group(GROUP_WEAKENED):
		add_to_group(GROUP_WEAKENED)
	AudioManager.play("weakened_telegraph", global_position)
	if weaken_timer != null:
		weaken_timer.wait_time = maxf(seconds, 0.5)
		weaken_timer.start()


func tame(player: Node) -> bool:
	if _dead or _tamed or not _weakened:
		return false
	_tamed = true
	_weakened = false
	_speed_multiplier = 0.85
	state = State.TAMED
	if is_in_group(GROUP_ABERRANT):
		remove_from_group(GROUP_ABERRANT)
	if is_in_group(GROUP_WEAKENED):
		remove_from_group(GROUP_WEAKENED)
	if not is_in_group(GROUP_PET):
		add_to_group(GROUP_PET)
	if player is Node3D:
		_player = player as Node3D

	if weaken_timer != null:
		weaken_timer.stop()

	AudioManager.play("collar_lock_hum", global_position)
	AudioManager.play("tame_success", global_position)
	AudioManager.play("pet_happy_chirp", global_position)

	if GameState.pet is Dictionary:
		var pet: Dictionary = GameState.pet
		pet["owned"] = true
		pet["id"] = aberrant_id
		pet["command"] = "Follow"
		pet["level"] = int(pet.get("level", 1))
		pet["xp"] = int(pet.get("xp", 0))
		pet["name"] = "Tamed " + aberrant_id.capitalize()
		GameState.pet = pet
	else:
		GameState.pet = {"owned": true, "id": aberrant_id, "name": "Tamed " + aberrant_id.capitalize(), "level": 1, "xp": 0, "command": "Follow"}
	GameState.set_flag("tamed_first_pet", true)
	EventBus.pet_tamed.emit(aberrant_id)
	EventBus.pet_command_changed.emit("Follow")
	EventBus.notification.emit("Neural link established with %s" % aberrant_id)
	EventBus.save_requested.emit()
	return true


func _apply_setup(id: String, weakened: bool) -> void:
	aberrant_id = id
	var is_pup := aberrant_id == "ash_pup"
	_max_health = 60.0 if is_pup else 90.0
	_current_health = _max_health
	health_component.setup(_max_health)
	_base_speed = 4.8 if is_pup else 3.7
	_speed_multiplier = 1.0
	_weakened = false
	_tamed = false
	_dead = false
	state = State.ROAM
	_spawn_position = global_position
	_roam_target = global_position
	_roam_timer = 0.0

	var scale_value := 0.85 if is_pup else 1.15
	scale = Vector3.ONE * scale_value
	_update_visuals(is_pup)

	if weakened:
		weaken(12.0)
	elif is_in_group(GROUP_WEAKENED):
		remove_from_group(GROUP_WEAKENED)


func _build_body() -> void:
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.25
	collision.shape = shape
	collision.position = Vector3(0.0, 0.65, 0.0)
	add_child(collision)

	var chitin_mat := WorldBuilder.make_material(Color(0.12, 0.10, 0.16), 0.15, 0.62, Color(0.05, 0.01, 0.08))
	var eye_mat := WorldBuilder.make_material(Color(0.18, 0.04, 0.28), 0.0, 0.35, Color(1.0, 0.18, 0.85))

	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	var body_cube := BoxMesh.new()
	body_cube.size = Vector3(0.85, 0.72, 1.25)
	_body_mesh.mesh = body_cube
	_body_mesh.material_override = chitin_mat
	_body_mesh.position = Vector3(0.0, 0.8, 0.0)
	add_child(_body_mesh)

	_head_mesh = MeshInstance3D.new()
	_head_mesh.name = "HeadMesh"
	var head_sphere := SphereMesh.new()
	head_sphere.radius = 0.33
	head_sphere.height = 0.58
	_head_mesh.mesh = head_sphere
	_head_mesh.material_override = chitin_mat
	_head_mesh.position = Vector3(0.0, 0.93, -0.72)
	_head_mesh.set_meta("weakpoint", true)
	add_child(_head_mesh)

	_eye_left = _make_eye(eye_mat, "EyeLeft", Vector3(-0.15, 1.0, -0.96))
	_eye_right = _make_eye(eye_mat, "EyeRight", Vector3(0.15, 1.0, -0.96))

	for leg_index in range(4):
		var leg := MeshInstance3D.new()
		leg.name = "Leg%d" % leg_index
		var leg_mesh := BoxMesh.new()
		leg_mesh.size = Vector3(0.13, 0.7, 0.13)
		leg.mesh = leg_mesh
		leg.material_override = chitin_mat
		var side := -1.0 if leg_index % 2 == 0 else 1.0
		var front := -0.4 if leg_index < 2 else 0.42
		leg.position = Vector3(side * 0.38, 0.35, front)
		leg.rotation.z = side * 0.22
		add_child(leg)


func _make_eye(material: Material, eye_name: String, position: Vector3) -> MeshInstance3D:
	var eye := MeshInstance3D.new()
	eye.name = eye_name
	var sphere := SphereMesh.new()
	sphere.radius = 0.07
	sphere.height = 0.14
	eye.mesh = sphere
	eye.material_override = material
	eye.position = position
	add_child(eye)
	return eye


func _update_visuals(is_pup: bool) -> void:
	var body_color := Color(0.14, 0.11, 0.19) if is_pup else Color(0.20, 0.13, 0.20)
	if _body_mesh != null:
		_body_mesh.material_override = WorldBuilder.make_material(body_color, 0.12, 0.65, Color(0.04, 0.01, 0.07))
	if _head_mesh != null:
		_head_mesh.material_override = WorldBuilder.make_material(body_color * 0.85, 0.15, 0.58, Color(0.06, 0.01, 0.1))


func _build_components() -> void:
	health_component = HealthComponent.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	stats_component = StatsComponent.new()
	stats_component.name = "StatsComponent"
	add_child(stats_component)


func _build_timer() -> void:
	weaken_timer = Timer.new()
	weaken_timer.name = "WeakenTimer"
	weaken_timer.one_shot = true
	weaken_timer.wait_time = 12.0
	add_child(weaken_timer)


func _connect_signals() -> void:
	health_component.health_changed.connect(_on_health_changed)
	health_component.died.connect(_on_died)
	weaken_timer.timeout.connect(_on_weaken_timer_timeout)


func _physics_process(delta: float) -> void:
	if _dead:
		velocity = Vector3.ZERO
		return

	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 22.0))
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _player == null or not is_instance_valid(_player):
		_player = _find_player()

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_roam_timer -= delta
	_update_audio(delta)

	if _tamed:
		_update_follow(delta)
		move_and_slide()
		return

	var distance_to_player := 999.0
	if _player != null:
		distance_to_player = global_position.distance_to(_player.global_position)

	if _weakened:
		state = State.WEAKENED
		_update_roam(delta, 1.4)
		move_and_slide()
		return

	if distance_to_player <= 14.0:
		if distance_to_player <= 1.8:
			state = State.ATTACK
			_try_attack(distance_to_player)
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			state = State.CHASE
			_chase_player(delta)
	elif state != State.ROAM:
		state = State.ROAM
		_roam_timer = 0.0
	else:
		_update_roam(delta, 1.0)

	move_and_slide()


func _find_player() -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group(GROUP_PLAYER):
		if is_instance_valid(node) and node is Node3D:
			return node as Node3D
	return null


func _update_roam(delta: float, speed_scale: float) -> void:
	if _roam_timer <= 0.0:
		_roam_timer = float(randf_range(2.0, 4.5))
		var angle := randf() * TAU
		var radius := randf_range(1.0, 5.0)
		_roam_target = _spawn_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	var to_target := _roam_target - global_position
	to_target.y = 0.0
	if to_target.length() < 0.5:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dir := to_target.normalized()
	var speed := _base_speed * _speed_multiplier * speed_scale * 0.45
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_face_direction(dir, delta)


func _chase_player(delta: float) -> void:
	if _player == null:
		_update_roam(delta, 1.0)
		return
	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	if to_player.length_squared() < 0.01:
		return
	var dir := to_player.normalized()
	var speed := _base_speed * _speed_multiplier
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_face_direction(dir, delta)


func _update_follow(_delta: float) -> void:
	if _player == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()
	if distance <= 2.0:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dir := to_player.normalized()
	var speed := _base_speed * _speed_multiplier
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	_face_direction(dir, 0.016)


func _try_attack(distance_to_player: float) -> void:
	if _attack_cooldown > 0.0 or _player == null or distance_to_player > 2.0:
		return
	_attack_cooldown = 1.25 if aberrant_id == "ash_pup" else 1.6
	var damage := 12.0 if aberrant_id == "ash_pup" else 18.0
	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	if to_player.length_squared() > 0.01:
		var dir := to_player.normalized()
		velocity.x = dir.x * 6.0
		velocity.z = dir.z * 6.0
	AudioManager.play("ashpup_growl" if aberrant_id == "ash_pup" else "aberrant_growl", global_position)
	var target_health: Node = _player.get_node_or_null("HealthComponent")
	if target_health != null and target_health.has_method("take_damage"):
		target_health.call("take_damage", damage, self, false)


func _face_direction(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.01:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 7.0, 0.0, 1.0))


func _update_audio(delta: float) -> void:
	_skitter_cooldown = maxf(0.0, _skitter_cooldown - delta)
	_breath_cooldown = maxf(0.0, _breath_cooldown - delta)
	_growl_cooldown = maxf(0.0, _growl_cooldown - delta)
	var moving := Vector2(velocity.x, velocity.z).length() > 1.0
	var prefix := "ashpup" if aberrant_id == "ash_pup" else "aberrant"
	if moving and _skitter_cooldown <= 0.0:
		_skitter_cooldown = float(randf_range(1.1, 2.1))
		AudioManager.play(prefix + "_skitter", global_position)
	if _breath_cooldown <= 0.0:
		_breath_cooldown = float(randf_range(3.5, 6.0))
		if prefix == "ashpup":
			AudioManager.play("ashpup_breath", global_position)
	if not _tamed and not _weakened and _growl_cooldown <= 0.0 and _player != null:
		if global_position.distance_to(_player.global_position) < 8.0:
			_growl_cooldown = float(randf_range(5.0, 9.0))
			AudioManager.play(prefix + "_growl", global_position)


func _on_health_changed(current: float, maximum: float) -> void:
	_current_health = current
	_max_health = maxf(maximum, 1.0)
	if not _tamed and not _weakened and current <= _max_health * 0.35:
		weaken(12.0)


func _on_died(_source: Node) -> void:
	if _dead:
		return
	_dead = true
	state = State.DEAD
	velocity = Vector3.ZERO
	if is_in_group(GROUP_ABERRANT):
		remove_from_group(GROUP_ABERRANT)
	if is_in_group(GROUP_WEAKENED):
		remove_from_group(GROUP_WEAKENED)
	if weaken_timer != null:
		weaken_timer.stop()
	AudioManager.play("hit_flesh", global_position)
	AudioManager.play("ashpup_growl" if aberrant_id == "ash_pup" else "aberrant_growl", global_position)
	_drop_loot()
	var timer := get_tree().create_timer(1.1)
	timer.timeout.connect(_finish_death)


func _drop_loot() -> void:
	var drops: Array[Dictionary] = []
	if aberrant_id == "ash_pup":
		drops = [
			{"item_id": "ammo_pistol", "amount": 8},
			{"item_id": "scrap", "amount": 1}
		]
	else:
		drops = [
			{"item_id": "ammo_smg", "amount": 12},
			{"item_id": "medkit", "amount": 1},
			{"item_id": "scrap", "amount": 2}
		]

	var parent := get_parent()
	if parent == null:
		return
	for drop in drops:
		var pickup := Pickup.new()
		parent.add_child(pickup)
		var offset := Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
		pickup.global_position = global_position + offset
		var unique := "%s_drop_%d_%s" % [aberrant_id, Time.get_ticks_msec(), str(drop.get("item_id", "scrap"))]
		pickup.configure(str(drop.get("item_id", "scrap")), int(drop.get("amount", 1)), unique)


func _finish_death() -> void:
	if is_inside_tree():
		queue_free()


func _on_weaken_timer_timeout() -> void:
	if _dead or _tamed:
		return
	_weakened = false
	_speed_multiplier = 1.0
	state = State.CHASE
	if is_in_group(GROUP_WEAKENED):
		remove_from_group(GROUP_WEAKENED)
