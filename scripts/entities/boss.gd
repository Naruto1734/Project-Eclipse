class_name Boss
extends CharacterBody3D

const GROUP_BOSS := "boss"
const GROUP_HURTBOX := "hurtbox"
const GROUP_PLAYER := "player"

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4

const WINDUP_SECONDS := 0.9

var boss_id := "vorgath"

var health_component: HealthComponent
var phase_controller: BossPhaseController

var _body_mesh: MeshInstance3D
var _head_mesh: MeshInstance3D
var _left_eye: MeshInstance3D
var _right_eye: MeshInstance3D

var _ready_done := false
var _pending_id := ""
var _dead := false
var _player: Node3D = null

var _current_form: Dictionary = {}
var _form_index := 0
var _damage_in_form := 0.0
var _attack_pending := false
var _windup_remaining := 0.0
var _attack_cooldown := 0.0
var _footstep_timer := 0.0


func _ready() -> void:
	add_to_group(GROUP_BOSS)
	add_to_group(GROUP_HURTBOX)
	set_meta("chitin", true)
	set_meta("flesh", true)
	collision_layer = LAYER_ENEMY
	collision_mask = LAYER_WORLD | LAYER_PLAYER

	_build_body()
	_build_components()
	_connect_signals()

	_ready_done = true
	_apply_setup(boss_id if not boss_id.is_empty() else "vorgath")


func setup(boss_id_value: String) -> void:
	boss_id = boss_id_value
	_pending_id = boss_id_value
	if _ready_done:
		_apply_setup(boss_id_value)


func take_damage(amount: float, source: Node = null, weakpoint: bool = false) -> bool:
	if _dead or phase_controller == null or phase_controller.is_defeated():
		return false
	return health_component.take_damage(amount, source, weakpoint)


func _apply_setup(id: String) -> void:
	boss_id = id if not id.is_empty() else "vorgath"
	_dead = false
	_form_index = 0
	_damage_in_form = 0.0
	_attack_pending = false
	_windup_remaining = 0.0
	_attack_cooldown = 1.5
	health_component.setup(100000.0)
	health_component.reset()
	phase_controller.setup(boss_id)
	_current_form = phase_controller.get_current_form()
	_apply_id_visuals(boss_id)


func _build_body() -> void:
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 1.15
	shape.height = 4.4
	collision.shape = shape
	collision.position = Vector3(0.0, 2.2, 0.0)
	add_child(collision)

	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	var body_cube := BoxMesh.new()
	body_cube.size = Vector3(2.3, 3.1, 1.5)
	_body_mesh.mesh = body_cube
	_body_mesh.position = Vector3(0.0, 2.1, 0.0)
	add_child(_body_mesh)

	_head_mesh = MeshInstance3D.new()
	_head_mesh.name = "HeadMesh"
	var head_sphere := SphereMesh.new()
	head_sphere.radius = 0.62
	head_sphere.height = 1.05
	_head_mesh.mesh = head_sphere
	_head_mesh.position = Vector3(0.0, 4.05, -0.2)
	_head_mesh.set_meta("weakpoint", true)
	add_child(_head_mesh)

	var eye_mat := WorldBuilder.make_material(Color(0.22, 0.04, 0.08), 0.0, 0.3, Color(1.0, 0.12, 0.18))
	_left_eye = _make_eye(eye_mat, "EyeLeft", Vector3(-0.28, 4.15, -0.72))
	_right_eye = _make_eye(eye_mat, "EyeRight", Vector3(0.28, 4.15, -0.72))

	for arm_index in range(2):
		var arm := MeshInstance3D.new()
		arm.name = "Arm%d" % arm_index
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.45, 2.2, 0.45)
		arm.mesh = arm_mesh
		var side := -1.0 if arm_index == 0 else 1.0
		arm.position = Vector3(side * 1.35, 2.2, 0.0)
		arm.rotation.z = side * 0.12
		add_child(arm)


func _make_eye(material: Material, eye_name: String, position: Vector3) -> MeshInstance3D:
	var eye := MeshInstance3D.new()
	eye.name = eye_name
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.2
	eye.mesh = sphere
	eye.material_override = material
	eye.position = position
	add_child(eye)
	return eye


func _build_components() -> void:
	health_component = HealthComponent.new()
	health_component.name = "HealthComponent"
	add_child(health_component)

	phase_controller = BossPhaseController.new()
	phase_controller.name = "BossPhaseController"
	add_child(phase_controller)


func _connect_signals() -> void:
	health_component.damaged.connect(_on_health_damaged)
	phase_controller.phase_changed.connect(_on_phase_changed)
	phase_controller.attack_requested.connect(_on_attack_requested)
	phase_controller.defeated.connect(_on_defeated)
	if not EventBus.boss_phase_changed.is_connected(_on_eventbus_phase_changed):
		EventBus.boss_phase_changed.connect(_on_eventbus_phase_changed)


func _apply_id_visuals(id: String) -> void:
	var body_color := Color(0.28, 0.06, 0.05)
	var eye_color := Color(1.0, 0.12, 0.12)
	match id:
		"director", "director_aris_thorne":
			body_color = Color(0.13, 0.15, 0.19)
			eye_color = Color(0.9, 0.75, 0.35)
		"husk", "the_husk":
			body_color = Color(0.62, 0.56, 0.43)
			eye_color = Color(1.0, 0.35, 0.1)
		"sovereign", "sovereign_of_ash":
			body_color = Color(0.16, 0.08, 0.25)
			eye_color = Color(0.85, 0.2, 1.0)
		"vorgath", "vorgath_flayed_hound", "the_flayed_hound":
			body_color = Color(0.3, 0.06, 0.05)
			eye_color = Color(1.0, 0.12, 0.12)
		_:
			body_color = Color(0.3, 0.06, 0.05)
	_set_materials(body_color, eye_color)
	scale = Vector3.ONE * (1.25 if id == "sovereign" else 1.0)


func _set_materials(body_color: Color, eye_color: Color) -> void:
	var body_mat := WorldBuilder.make_material(body_color, 0.2, 0.6, body_color * 0.12)
	if _body_mesh != null:
		_body_mesh.material_override = body_mat
	if _head_mesh != null:
		_head_mesh.material_override = WorldBuilder.make_material(body_color * 0.8, 0.25, 0.52, body_color * 0.16)
	var eye_mat := WorldBuilder.make_material(eye_color * 0.4, 0.0, 0.25, eye_color)
	if _left_eye != null:
		_left_eye.material_override = eye_mat
	if _right_eye != null:
		_right_eye.material_override = eye_mat


func _physics_process(delta: float) -> void:
	if _dead or phase_controller == null:
		velocity = Vector3.ZERO
		return

	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 22.0))
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _player == null or not is_instance_valid(_player):
		_player = _find_player()

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_update_windup(delta)

	if _attack_pending:
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_move_toward_player(delta)

	move_and_slide()
	_update_footsteps(delta)

	if _player != null and _attack_cooldown <= 0.0 and global_position.distance_to(_player.global_position) < 9.0:
		_attack_cooldown = 2.4
		phase_controller.request_attack()


func _find_player() -> Node3D:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group(GROUP_PLAYER):
		if is_instance_valid(node) and node is Node3D:
			return node as Node3D
	return null


func _move_toward_player(delta: float) -> void:
	if _player == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()
	if distance < 3.2:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dir := to_player.normalized()
	var speed := float(_current_form.get("speed", 2.6))
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 3.0, 0.0, 1.0))


func _update_windup(delta: float) -> void:
	if not _attack_pending:
		return
	_windup_remaining -= delta
	if _windup_remaining <= 0.0:
		_resolve_attack()


func _on_attack_requested(_attack_name: String) -> void:
	if _dead:
		return
	_attack_pending = true
	_windup_remaining = WINDUP_SECONDS
	var telegraph := str(_current_form.get("telegraph_cue", "boss_charge_windup"))
	if telegraph.is_empty():
		telegraph = "boss_charge_windup"
	AudioManager.play(telegraph, global_position)


func _resolve_attack() -> void:
	_attack_pending = false
	var attack_cue := str(_current_form.get("attack_cue", "boss_roar"))
	if attack_cue.is_empty():
		attack_cue = "boss_roar"
	AudioManager.play(attack_cue, global_position)
	AudioManager.play("boss_ground_shake", global_position)

	if _player == null or not is_instance_valid(_player):
		return
	if global_position.distance_to(_player.global_position) > 4.6:
		return
	var target_health: Node = _player.get_node_or_null("HealthComponent")
	if target_health == null or not target_health.has_method("take_damage"):
		return
	var damage := float(_current_form.get("damage", 24.0))
	target_health.call("take_damage", damage, self, false)


func _update_footsteps(delta: float) -> void:
	if not is_on_floor():
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.4:
		return
	_footstep_timer -= delta
	if _footstep_timer > 0.0:
		return
	_footstep_timer = clampf(1.15 - speed * 0.12, 0.45, 1.15)
	AudioManager.play("boss_footfall", global_position)


func _on_health_damaged(amount: float, _source: Node) -> void:
	if _dead or phase_controller == null or phase_controller.is_defeated():
		return
	_damage_in_form += amount
	phase_controller.take_damage(amount)


func _on_phase_changed(_boss_id_value: String, form_index: int, _form_name: String) -> void:
	_form_index = form_index
	_damage_in_form = 0.0
	_current_form = phase_controller.get_current_form()
	_apply_phase_visual(form_index, true)
	var transition_cue := str(_current_form.get("transition_cue", "boss_roar"))
	if transition_cue.is_empty():
		transition_cue = "boss_roar"
	AudioManager.play(transition_cue, global_position)


func _apply_phase_visual(form_index: int, play_transition_cue: bool) -> void:
	match form_index:
		1:
			scale = Vector3.ONE * 1.1
			_set_materials(Color(0.42, 0.38, 0.30), Color(1.0, 0.28, 0.08))
			if play_transition_cue:
				AudioManager.play("boss_form2_mutate", global_position)
		2:
			scale = Vector3.ONE * 1.28
			_set_materials(Color(0.18, 0.07, 0.28), Color(0.85, 0.2, 1.0))
			if play_transition_cue:
				AudioManager.play("boss_form3_awaken", global_position)
		_:
			_apply_id_visuals(boss_id)


func _on_eventbus_phase_changed(boss_id_value: String, form_index: int, _form_name: String) -> void:
	if not boss_id_value.is_empty() and boss_id_value != boss_id:
		return
	if phase_controller == null:
		return
	_form_index = form_index
	_damage_in_form = 0.0
	_current_form = phase_controller.get_current_form()
	_apply_phase_visual(form_index, false)


func _on_defeated(_boss_id: String) -> void:
	if _dead:
		return
	_dead = true
	_attack_pending = false
	velocity = Vector3.ZERO
	AudioManager.play("boss_defeat", global_position)
	AudioManager.play("boss_loot_fanfare", global_position)
	GameState.set_flag("arena_gate_open", true)
	EventBus.notification.emit("Arena gate unlocked. Boss loot secured.")
	EventBus.save_requested.emit()
