class_name Player
extends CharacterBody3D

const GROUP_PLAYER := "player"
const GROUP_INTERACTABLE := "interactable"
const GROUP_ABERRANT := "aberrant"
const GROUP_PET := "pet"

const LAYER_WORLD := 1
const LAYER_ENEMY := 4
const LAYER_PROP := 8

const WALK_SPEED := 5.2
const SPRINT_SPEED := 8.6
const CROUCH_SPEED := 2.6
const DODGE_SPEED := 12.0
const DODGE_SECONDS := 0.4
const DODGE_COOLDOWN := 1.1
const JUMP_VELOCITY := 8.2
const INTERACT_RADIUS := 3.2
const TAME_RADIUS := 4.0

const WEAPON_SLOTS := ["pistol", "smg", "shotgun", "ar", "sniper"]

var health_component: HealthComponent
var stats_component: StatsComponent
var weapon_component: WeaponComponent

var camera_pivot: Node3D
var camera: Camera3D
var muzzle: Marker3D
var collision_shape: CollisionShape3D
var capsule_shape: CapsuleShape3D

var _camera_yaw := 0.0
var _camera_pitch := -0.12
var _spawn_position := Vector3.ZERO
var _last_safe_position := Vector3.ZERO
var _last_safe_timer := 0.0

var _max_health := 100.0
var _current_health := 100.0
var _max_stamina := 100.0
var _stamina := 100.0
var _stamina_regen := 12.0
var _stamina_regen_wait := 0.0
var _pant_cooldown := 0.0
var _serum_timer := 18.0
var _heartbeat_timer := 0.0

var _dodge_time := 0.0
var _dodge_cooldown := 0.0
var _dodge_dir := Vector3.FORWARD
var _is_sprinting := false
var _is_crouching := false
var _crouch_shape_active := false
var _was_on_floor := true

var _footstep_timer := 0.0
var _interact_target: Node = null
var _last_prompt := ""

var _is_dead := false
var _aiming_active := false
var _virtual_now := {}
var _virtual_fresh := {}
var _consumable_cooldowns := {}
var _stats_refresh_timer := 0.0


func _ready() -> void:
	add_to_group(GROUP_PLAYER)
	collision_layer = 2
	collision_mask = LAYER_WORLD | LAYER_ENEMY | LAYER_PROP

	_build_body()
	_build_camera()
	_build_components()
	_connect_signals()

	_spawn_position = global_position
	_last_safe_position = global_position
	_camera_yaw = rotation.y

	_refresh_stats()
	_max_stamina = maxf(_max_stamina, 1.0)
	_stamina = _max_stamina
	_emit_stamina()

	var max_hp := stats_component.get_stat("max_health")
	if max_hp <= 0.0:
		max_hp = float(GameState.get_stat("max_health"))
	if max_hp <= 0.0:
		max_hp = 100.0
	_max_health = max_hp
	_current_health = max_hp
	health_component.setup(max_hp)

	var start_weapon := "pistol"
	var equipped: Variant = GameState.equipped_weapon
	if typeof(equipped) == TYPE_STRING and not String(equipped).is_empty():
		start_weapon = String(equipped)
	weapon_component.setup(self, start_weapon)


func _exit_tree() -> void:
	if _mouse_is_captured():
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func setup(spawn_position: Vector3, spawn_yaw_degrees: float = 0.0) -> void:
	global_position = spawn_position
	_spawn_position = spawn_position
	_last_safe_position = spawn_position
	_camera_yaw = deg_to_rad(spawn_yaw_degrees)
	rotation.y = deg_to_rad(spawn_yaw_degrees)
	velocity = Vector3.ZERO
	if camera_pivot != null:
		camera_pivot.rotation.y = _camera_yaw


func get_muzzle_position() -> Vector3:
	if muzzle != null:
		return muzzle.global_position
	return global_position + Vector3.UP * 1.3


func get_aim_direction() -> Vector3:
	if camera == null:
		return -transform.basis.z.normalized()
	return -camera.global_transform.basis.z.normalized()


func get_ignore_body() -> Node:
	return self


func _build_body() -> void:
	collision_shape = CollisionShape3D.new()
	collision_shape.name = "CollisionShape3D"
	capsule_shape = CapsuleShape3D.new()
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.8
	collision_shape.shape = capsule_shape
	collision_shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(collision_shape)

	var coat_mat := WorldBuilder.make_material(Color(0.17, 0.19, 0.21), 0.05, 0.85)
	var skin_mat := WorldBuilder.make_material(Color(0.52, 0.40, 0.32), 0.0, 0.9)

	var torso := MeshInstance3D.new()
	torso.name = "TorsoMesh"
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34
	torso_mesh.height = 1.15
	torso.mesh = torso_mesh
	torso.material_override = coat_mat
	torso.position = Vector3(0.0, 1.12, 0.0)
	add_child(torso)

	var head := MeshInstance3D.new()
	head.name = "HeadMesh"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.83, 0.0)
	add_child(head)


func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	camera_pivot.rotation.y = _camera_yaw
	add_child(camera_pivot)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 72.0
	camera.near = 0.05
	camera.far = 600.0
	camera_pivot.add_child(camera)

	muzzle = Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0.25, 1.35, -0.55)
	add_child(muzzle)

	_update_camera(0.0)


func _build_components() -> void:
	health_component = HealthComponent.new()
	health_component.name = "HealthComponent"
	add_child(health_component)

	stats_component = StatsComponent.new()
	stats_component.name = "StatsComponent"
	add_child(stats_component)

	weapon_component = WeaponComponent.new()
	weapon_component.name = "WeaponComponent"
	add_child(weapon_component)


func _connect_signals() -> void:
	health_component.health_changed.connect(_on_health_changed)
	health_component.died.connect(_on_died)

	if not EventBus.settings_changed.is_connected(_refresh_stats):
		EventBus.settings_changed.connect(_refresh_stats)
	if not EventBus.inventory_changed.is_connected(_refresh_stats):
		EventBus.inventory_changed.connect(_refresh_stats)
	if not EventBus.skill_points_changed.is_connected(_on_skill_points_changed):
		EventBus.skill_points_changed.connect(_on_skill_points_changed)


func _refresh_stats() -> void:
	if stats_component == null:
		return
	stats_component.configure_from_player_state()
	var stamina_stat := stats_component.get_stat("max_stamina")
	if stamina_stat <= 0.0:
		stamina_stat = float(GameState.get_stat("max_stamina"))
	if stamina_stat <= 0.0:
		stamina_stat = 100.0
	_max_stamina = stamina_stat
	_stamina = clampf(_stamina, 0.0, _max_stamina)
	_stamina_regen = maxf(stats_component.get_stat("stamina_regen"), 1.0)
	_emit_stamina()


func _on_skill_points_changed(_points: int) -> void:
	_refresh_stats()


func _process(delta: float) -> void:
	if _is_dead:
		return

	_update_virtual_actions()
	_update_timers(delta)
	_update_aim_and_camera(delta)
	_handle_actions()
	_update_prompts()

	_stats_refresh_timer += delta
	if _stats_refresh_timer >= 1.0:
		_stats_refresh_timer = 0.0
		_refresh_stats()


func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector3.ZERO
		return

	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 22.0))
	var was_on_floor := is_on_floor()

	if not is_on_floor():
		velocity.y -= gravity * delta

	if _dodge_time > 0.0:
		_dodge_time = maxf(0.0, _dodge_time - delta)
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
	else:
		_apply_walking_velocity(delta)

	move_and_slide()

	if is_on_floor() and not was_on_floor and velocity.y <= 0.0:
		AudioManager.play("jump_land", global_position)
		_was_on_floor = true
	elif not is_on_floor():
		_was_on_floor = false

	_update_footsteps(delta)
	_update_safe_position(delta)


func _apply_walking_velocity(delta: float) -> void:
	var input := InputRouter.get_move_vector()
	if input.length() > 1.0:
		input = input.normalized()

	var forward := Vector3.FORWARD.rotated(Vector3.UP, _camera_yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, _camera_yaw)
	var move_dir := right * input.x + forward * (-input.y)
	if move_dir.length_squared() > 1.0:
		move_dir = move_dir.normalized()

	var speed := WALK_SPEED
	if _is_crouching:
		speed = CROUCH_SPEED
	elif _is_sprinting and _stamina > 1.0 and move_dir.length_squared() > 0.01:
		speed = SPRINT_SPEED
		_stamina = maxf(0.0, _stamina - 18.0 * delta)
		_stamina_regen_wait = 0.4
		_emit_stamina()

	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed

	if move_dir.length_squared() > 0.01:
		var facing := _camera_yaw if (_aiming_active or InputRouter.aiming) else atan2(-move_dir.x, -move_dir.z)
		rotation.y = facing


func _update_timers(delta: float) -> void:
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	_pant_cooldown = maxf(0.0, _pant_cooldown - delta)
	_serum_timer -= delta
	if _serum_timer <= 0.0:
		_serum_timer = float(randf_range(16.0, 24.0))
		AudioManager.play("serum_pulse", global_position)

	if _stamina_regen_wait > 0.0:
		_stamina_regen_wait = maxf(0.0, _stamina_regen_wait - delta)
	elif _dodge_time <= 0.0 and _stamina < _max_stamina:
		var before := _stamina
		_stamina = minf(_max_stamina, _stamina + _stamina_regen * delta)
		if not is_equal_approx(before, _stamina):
			_emit_stamina()

	if _stamina < _max_stamina * 0.25 and _pant_cooldown <= 0.0:
		_pant_cooldown = 5.0
		AudioManager.play("stamina_pant", global_position)

	_update_consumable_cooldowns(delta)

	var max_hp := maxf(_max_health, 1.0)
	var current_hp := _current_health
	if current_hp < max_hp * 0.25:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = 1.15
			AudioManager.play("low_hp_heartbeat", global_position)
	else:
		_heartbeat_timer = 0.0


func _update_consumable_cooldowns(delta: float) -> void:
	if _consumable_cooldowns.is_empty():
		return
	var still_active := false
	for item_id in _consumable_cooldowns.keys():
		var remaining := float(_consumable_cooldowns[item_id]) - delta
		if remaining > 0.0:
			_consumable_cooldowns[item_id] = remaining
			still_active = true
		else:
			_consumable_cooldowns.erase(item_id)
			EventBus.consumable_changed.emit(String(item_id), 0.0)
	if still_active:
		for item_id in _consumable_cooldowns.keys():
			EventBus.consumable_changed.emit(String(item_id), float(_consumable_cooldowns[item_id]))


func _update_virtual_actions() -> void:
	_virtual_fresh.clear()
	var watched := [
		"sprint", "crouch", "aim", "fire", "jump", "dodge", "reload",
		"weapon_1", "weapon_2", "weapon_3", "weapon_4", "weapon_5", "weapon_cycle",
		"interact", "medkit", "drink", "tame", "command", "menu", "pause"
	]
	for action in watched:
		var now := false
		if InputRouter.has_method("is_action_pressed"):
			now = bool(InputRouter.call("is_action_pressed", String(action)))
		var previous := bool(_virtual_now.get(action, false))
		_virtual_now[action] = now
		_virtual_fresh[action] = now and not previous


func _held(action: String) -> bool:
	return Input.is_action_pressed(action) or bool(_virtual_now.get(action, false))


func _just_pressed(action: String) -> bool:
	return Input.is_action_just_pressed(action) or bool(_virtual_fresh.get(action, false))


func _router_bool(property_name: String) -> bool:
	if InputRouter == null:
		return false
	var value: Variant = InputRouter.get(property_name)
	return value == true


func _update_aim_and_camera(delta: float) -> void:
	# Right-stick / touch-drag look (BGMI/GTA-style): horizontal = yaw, vertical = pitch.
	var look := InputRouter.get_aim_vector()
	if look.length_squared() > 0.01:
		_camera_yaw -= look.x * delta * 2.8
		_camera_pitch = clampf(_camera_pitch - look.y * delta * 2.1, -0.95, 0.55)
	# Discrete look delta from touch-drag area (pixels-per-frame scaled by router).
	var look_delta: Vector2 = Vector2.ZERO
	if InputRouter != null and "look_delta" in InputRouter:
		look_delta = InputRouter.look_delta
	if look_delta.length_squared() > 0.001:
		_camera_yaw -= look_delta.x * 0.0045
		_camera_pitch = clampf(_camera_pitch - look_delta.y * 0.0040, -0.95, 0.55)
	_update_camera(delta)


func _update_camera(_delta: float) -> void:
	if camera_pivot == null or camera == null:
		return

	var aim := _aiming_active or bool(InputRouter.aiming)
	var distance := 4.6 if not aim else 2.7
	var height_offset := 0.35 if not aim else 0.15
	var target := camera_pivot.global_position + Vector3.UP * height_offset
	var desired := target + Vector3.BACK.rotated(Vector3.UP, _camera_yaw) * distance
	desired += Vector3.UP * (_camera_pitch * distance * 0.65)

	var world := get_world_3d()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state if world != null else null
	if space != null and target.distance_to(desired) > 0.1:
		var query := PhysicsRayQueryParameters3D.create(target, desired)
		query.exclude = [self]
		query.collision_mask = LAYER_WORLD | LAYER_PROP
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit.has("position"):
			var hit_pos: Variant = hit.get("position", desired)
			if hit_pos is Vector3:
				desired = (hit_pos as Vector3).lerp(target, 0.08)

	camera.global_position = desired
	if camera.global_position.distance_squared_to(target) > 0.0001:
		camera.look_at(target, Vector3.UP)
	camera_pivot.rotation.y = _camera_yaw

	var aim_dir := get_aim_direction()
	var right := aim_dir.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01:
		right = transform.basis.x.normalized()
	muzzle.global_position = global_position + Vector3.UP * 1.35 + aim_dir * 0.55 + right * 0.22
	if aim_dir.length_squared() > 0.0001:
		muzzle.look_at(muzzle.global_position + aim_dir, Vector3.UP)


func _set_aiming(value: bool) -> void:
	# BGMI/GTA-style: hold RMB/aim to enter ADS and capture mouse for look.
	# On touch, aiming is a state only (no mouse capture).
	if value == _aiming_active:
		return
	_aiming_active = value
	if not OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
		if value and not _mouse_is_captured():
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif not value and _mouse_is_captured():
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _mouse_is_captured() -> bool:
	return Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if _is_dead:
		return
	if event is InputEventMouseMotion and _aiming_active:
		var mouse_event := event as InputEventMouseMotion
		_camera_yaw -= mouse_event.relative.x * 0.0022
		_camera_pitch = clampf(_camera_pitch - mouse_event.relative.y * 0.0018, -0.95, 0.55)


func _handle_actions() -> void:
	_is_sprinting = _held("sprint") or _router_bool("sprint_override")
	_is_crouching = _held("crouch")
	_apply_crouch_shape(_is_crouching)
	var aim_held := bool(InputRouter.aiming) or _held("aim")
	_set_aiming(aim_held)

	if _just_pressed("jump") and is_on_floor() and _dodge_time <= 0.0:
		velocity.y = JUMP_VELOCITY
		AudioManager.play("jump_takeoff", global_position)

	if _just_pressed("dodge") and _dodge_cooldown <= 0.0 and _stamina >= 22.0 and _dodge_time <= 0.0:
		_start_dodge()

	if weapon_component != null:
		if _held("fire") or bool(InputRouter.firing):
			weapon_component.try_fire()
		if _just_pressed("reload"):
			weapon_component.start_reload()
		if _just_pressed("weapon_1"):
			_select_weapon_slot(0)
		if _just_pressed("weapon_2"):
			_select_weapon_slot(1)
		if _just_pressed("weapon_3"):
			_select_weapon_slot(2)
		if _just_pressed("weapon_4"):
			_select_weapon_slot(3)
		if _just_pressed("weapon_5"):
			_select_weapon_slot(4)
		if _just_pressed("weapon_cycle"):
			weapon_component.cycle_weapon(1)

	if _just_pressed("medkit"):
		_use_medkit()
	if _just_pressed("drink"):
		_use_drink()
	if _just_pressed("tame"):
		_try_tame()
	if _just_pressed("command"):
		_cycle_pet_command()
	if _just_pressed("interact"):
		_try_interact()
	if _just_pressed("menu"):
		_open_menu(0)
	if _just_pressed("pause"):
		_toggle_pause()


func _apply_crouch_shape(crouching: bool) -> void:
	if capsule_shape == null or collision_shape == null or _crouch_shape_active == crouching:
		return
	_crouch_shape_active = crouching
	capsule_shape.height = 1.1 if crouching else 1.8
	collision_shape.position.y = 0.55 if crouching else 0.9


func _start_dodge() -> void:
	var input := InputRouter.get_move_vector()
	var forward := Vector3.FORWARD.rotated(Vector3.UP, _camera_yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, _camera_yaw)
	_dodge_dir = right * input.x + forward * (-input.y)
	if _dodge_dir.length_squared() < 0.01:
		_dodge_dir = -transform.basis.z
	_dodge_dir.y = 0.0
	_dodge_dir = _dodge_dir.normalized()
	_dodge_time = DODGE_SECONDS
	_dodge_cooldown = DODGE_COOLDOWN
	_stamina = maxf(0.0, _stamina - 22.0)
	_stamina_regen_wait = 0.9
	_emit_stamina()
	if health_component != null:
		health_component.set_invulnerable(DODGE_SECONDS)
	AudioManager.play("dodge_cloth", global_position)
	AudioManager.play("dodge_impact", global_position)


func _select_weapon_slot(index: int) -> void:
	if index < 0 or index >= WEAPON_SLOTS.size():
		return
	weapon_component.set_weapon(WEAPON_SLOTS[index])


func _use_medkit() -> void:
	if _consumable_cooldowns.has("medkit"):
		return
	if not GameState.consume_item("medkit"):
		EventBus.notification.emit("No medkit available")
		AudioManager.play_2d("ui_error")
		return
	AudioManager.play("medkit_zip", global_position)
	if health_component != null:
		health_component.heal(55.0)
	AudioManager.play("medkit_heal", global_position)
	EventBus.consumable_changed.emit("medkit", 6.0)
	_consumable_cooldowns["medkit"] = 6.0
	EventBus.inventory_changed.emit()


func _use_drink() -> void:
	if _consumable_cooldowns.has("drink"):
		return
	var drink_id := ""
	for candidate in ["tactical_drink", "energy_drink", "water"]:
		if GameState.has_item(String(candidate), 1):
			drink_id = String(candidate)
			break
	if drink_id.is_empty() or not GameState.consume_item(drink_id):
		EventBus.notification.emit("No drink available")
		AudioManager.play_2d("ui_error")
		return

	AudioManager.play("drink_crack", global_position)
	AudioManager.play("drink_gulp", global_position)
	var stat_id := "stamina_regen"
	var amount := 3.0
	var duration := 8.0
	if drink_id == "tactical_drink":
		stat_id = "move_speed"
		amount = 2.4
		duration = 12.0
	elif drink_id == "energy_drink":
		stat_id = "max_stamina"
		amount = 25.0
		duration = 15.0
	if stats_component != null:
		stats_component.apply_buff(stat_id, amount, duration)
	EventBus.consumable_changed.emit("drink", 4.0)
	_consumable_cooldowns["drink"] = 4.0
	EventBus.inventory_changed.emit()


func _try_tame() -> void:
	var target := _find_weakened_aberrant(TAME_RADIUS)
	if target == null:
		EventBus.notification.emit("No weakened Aberrant in range")
		return
	if not GameState.has_item("neural_collar", 1):
		EventBus.notification.emit("Neural Collar required")
		AudioManager.play_2d("ui_error")
		return
	if not GameState.consume_item("neural_collar"):
		return
	AudioManager.play("collar_launch", global_position)
	var tamed := false
	if target.has_method("tame"):
		tamed = bool(target.call("tame", self))
	if tamed:
		EventBus.inventory_changed.emit()
	else:
		EventBus.notification.emit("Taming failed")
		AudioManager.play_2d("ui_error")


func _cycle_pet_command() -> void:
	var pet := _find_first_pet()
	if pet == null:
		EventBus.notification.emit("No companion active")
		return

	var next_command := ""
	if pet.has_method("cycle_command"):
		next_command = str(pet.call("cycle_command"))
	if next_command.is_empty():
		next_command = _advance_command(_command_from_state())
	if GameState.pet is Dictionary:
		GameState.pet["command"] = next_command
	EventBus.pet_command_changed.emit(next_command)
	var ack_cue := "pet_follow_ack"
	if next_command == "Attack":
		ack_cue = "pet_attack_ack"
	elif next_command == "Guard":
		ack_cue = "pet_guard_ack"
	AudioManager.play(ack_cue, global_position)


func _command_from_state() -> String:
	var pet: Variant = GameState.pet
	if pet is Dictionary:
		var command: Variant = (pet as Dictionary).get("command", "Follow")
		return str(command)
	return "Follow"


func _advance_command(current: String) -> String:
	match current:
		"Follow":
			return "Attack"
		"Attack":
			return "Guard"
		_:
			return "Follow"


func _find_first_pet() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group(GROUP_PET):
		if is_instance_valid(node) and node != self:
			return node
	return null


func _find_weakened_aberrant(radius: float) -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var best: Node = null
	var best_distance := radius
	for node in tree.get_nodes_in_group(GROUP_ABERRANT):
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		if node.has_method("is_tamed") and bool(node.call("is_tamed")):
			continue
		if node.has_method("is_weakened") and not bool(node.call("is_weakened")):
			continue
		if node is Node3D:
			var distance := global_position.distance_to((node as Node3D).global_position)
			if distance < best_distance:
				best_distance = distance
				best = node
	return best


func _update_prompts() -> void:
	var target := _find_nearest_interactable(INTERACT_RADIUS)
	_interact_target = target
	var prompt := ""
	if target != null and target.has_method("get_prompt"):
		prompt = str(target.call("get_prompt", self))
	if prompt != _last_prompt:
		_last_prompt = prompt
		EventBus.interact_prompt_changed.emit(prompt)


func _find_nearest_interactable(radius: float) -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var best: Node = null
	var best_distance := radius
	for node in tree.get_nodes_in_group(GROUP_INTERACTABLE):
		if not is_instance_valid(node) or node == self or not node.is_inside_tree():
			continue
		if node is Node3D:
			var distance := global_position.distance_to((node as Node3D).global_position)
			if distance < best_distance:
				best_distance = distance
				best = node
	return best


func _try_interact() -> void:
	var target := _interact_target
	if target == null or not is_instance_valid(target):
		target = _find_nearest_interactable(INTERACT_RADIUS)
	if target == null:
		return
	if target.has_method("interact"):
		target.call("interact", self)


func _open_menu(tab_index: int) -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("hud"):
		if node.has_method("open_menu"):
			node.call("open_menu", tab_index)
			return
	EventBus.notification.emit("Menu unavailable")


func _toggle_pause() -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.paused = not tree.paused
	EventBus.notification.emit("Paused" if tree.paused else "Resumed")


func _update_footsteps(delta: float) -> void:
	if not is_on_floor() or _dodge_time > 0.0:
		return
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if planar_speed < 0.6:
		_footstep_timer = 0.0
		return

	_footstep_timer -= delta
	if _footstep_timer > 0.0:
		return

	var surface := _find_surface_type()
	var gait := "walk"
	if _is_crouching:
		gait = "crouch"
		_footstep_timer = 0.72
	elif _is_sprinting and _stamina > 1.0:
		gait = "sprint"
		_footstep_timer = 0.31
	else:
		_footstep_timer = clampf(0.62 - planar_speed * 0.018, 0.38, 0.62)
	AudioManager.play("footstep_%s_%s" % [surface, gait], global_position)


func _find_surface_type() -> String:
	var world := get_world_3d()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state if world != null else null
	if space == null:
		return "concrete"
	var from := global_position + Vector3.UP * 0.45
	var to := global_position + Vector3.DOWN * 0.75
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	query.collision_mask = LAYER_WORLD | LAYER_PROP
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return "concrete"

	var collider: Variant = hit.get("collider", null)
	if collider is Node:
		var node := collider as Node
		if node.has_meta("surface_type"):
			return str(node.get_meta("surface_type", "concrete"))
		var mesh_node := node.get_node_or_null("Mesh")
		if mesh_node != null and mesh_node.has_meta("surface_type"):
			return str(mesh_node.get_meta("surface_type", "concrete"))
		for child in node.get_children():
			if child is MeshInstance3D and child.has_meta("surface_type"):
				return str(child.get_meta("surface_type", "concrete"))
	return "concrete"


func _update_safe_position(delta: float) -> void:
	_last_safe_timer += delta
	if _last_safe_timer < 2.0 or not is_on_floor():
		return
	_last_safe_timer = 0.0
	_last_safe_position = global_position
	if GameState.progression is Dictionary:
		GameState.progression["last_safe_position"] = {
			"x": _last_safe_position.x,
			"y": _last_safe_position.y,
			"z": _last_safe_position.z,
			"zone": GameState.current_zone
		}


func _emit_stamina() -> void:
	EventBus.stamina_changed.emit(_stamina, _max_stamina)


func _on_health_changed(current: float, maximum: float) -> void:
	_max_health = maxf(maximum, 1.0)
	_current_health = current


func _on_died(_source: Node) -> void:
	if _is_dead:
		return
	_is_dead = true
	velocity = Vector3.ZERO
	_set_aiming(false)
	EventBus.notification.emit("Kaelen has fallen. Re-entering the zone...")
	var timer := get_tree().create_timer(1.6)
	timer.timeout.connect(_respawn)


func _respawn() -> void:
	if not is_inside_tree():
		return
	ZoneRouter.reload_zone()
