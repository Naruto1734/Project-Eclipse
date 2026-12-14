class_name PetAI
extends Node

## Simple tamed-companion brain: Follow / Attack / Guard.

enum Command { FOLLOW, ATTACK, GUARD }

const COMMAND_NAMES := ["Follow", "Attack", "Guard"]
const DETECT_RADIUS: float = 12.0
const FOLLOW_STOP_DISTANCE: float = 1.2
const ATTACK_STOP_DISTANCE: float = 1.5
const GUARD_RADIUS: float = 2.5
const MOVE_SPEED: float = 6.0
const GRAVITY: float = 22.0

var host: CharacterBody3D = null
var player: Node3D = null
var command: String = "Follow"
var command_target_node: Node3D = null

var _guard_anchor: Vector3 = Vector3.ZERO
var _has_guard_anchor: bool = false
var _growl_ready_msec: int = 0
var _attack_cue_ready_msec: int = 0

func _ready() -> void:
	_growl_ready_msec = Time.get_ticks_msec() + int(randf_range(3.0, 8.0) * 1000.0)

func setup(host: CharacterBody3D, player: Node3D) -> void:
	self.host = host
	self.player = player
	command_target_node = null
	_has_guard_anchor = false
	set_command("Follow")

func set_command(next_command: String) -> void:
	var normalized: String = next_command.strip_edges().to_lower()
	match normalized:
		"attack":
			command = "Attack"
		"guard":
			command = "Guard"
		_:
			command = "Follow"

	if command == "Guard":
		_has_guard_anchor = false
	if command != "Attack":
		command_target_node = null

	_emit_command_changed()
	_play_cue(_ack_cue(command))

func cycle_command() -> String:
	var index: int = COMMAND_NAMES.find(command)
	if index < 0:
		index = 0
	else:
		index = (index + 1) % COMMAND_NAMES.size()
	var next_command: String = COMMAND_NAMES[index]
	set_command(next_command)
	return next_command

func command_target(target: Node3D) -> void:
	if _is_target_valid(target):
		command_target_node = target
		if command != "Attack":
			set_command("Attack")
	else:
		command_target_node = null

func _physics_process(delta: float) -> void:
	if not is_instance_valid(host) or not is_instance_valid(player):
		return

	var desired: Vector3 = host.global_position
	var stop_distance: float = FOLLOW_STOP_DISTANCE

	match command:
		"Attack":
			var target: Node3D = _active_target()
			if target == null:
				desired = _follow_position()
			else:
				desired = target.global_position
				stop_distance = ATTACK_STOP_DISTANCE
				_play_attack_cue_if_near(target)
		"Guard":
			if not _has_guard_anchor:
				_guard_anchor = _guard_position()
				_has_guard_anchor = true
			desired = _guard_anchor
			stop_distance = 0.35
			if host.global_position.distance_to(_guard_anchor) > GUARD_RADIUS:
				stop_distance = FOLLOW_STOP_DISTANCE
		_:
			desired = _follow_position()

	_steer_toward(desired, stop_distance, delta)
	_play_occasional_growl()

func _steer_toward(desired: Vector3, stop_distance: float, delta: float) -> void:
	var offset: Vector3 = desired - host.global_position
	offset.y = 0.0
	var distance: float = offset.length()

	if distance > stop_distance:
		var direction: Vector3 = offset / maxf(distance, 0.0001)
		var target_velocity: Vector3 = direction * MOVE_SPEED
		var blend: float = 1.0 - exp(-delta * 8.0)
		host.velocity.x = lerpf(host.velocity.x, target_velocity.x, blend)
		host.velocity.z = lerpf(host.velocity.z, target_velocity.z, blend)
	else:
		var brake: float = MOVE_SPEED * delta * 4.0
		host.velocity.x = move_toward(host.velocity.x, 0.0, brake)
		host.velocity.z = move_toward(host.velocity.z, 0.0, brake)

	if not host.is_on_floor():
		host.velocity.y = move_toward(host.velocity.y, -GRAVITY, GRAVITY * delta)
	else:
		host.velocity.y = minf(host.velocity.y, 0.0)

	host.move_and_slide()

func _active_target() -> Node3D:
	if _is_target_valid(command_target_node):
		return command_target_node
	command_target_node = null
	return _find_nearby_enemy()

func _find_nearby_enemy() -> Node3D:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null:
		return null

	var best: Node3D = null
	var best_distance: float = DETECT_RADIUS
	var groups: Array[String] = ["aberrant", "boss"]
	for group_name in groups:
		for node in tree.get_nodes_in_group(group_name):
			var candidate: Node3D = node as Node3D
			if not _is_target_valid(candidate):
				continue
			var distance: float = host.global_position.distance_to(candidate.global_position)
			if distance < best_distance:
				best_distance = distance
				best = candidate
	return best

func _is_target_valid(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("is_weakened") and bool(target.call("is_weakened")):
		return false
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		return false
	return true

func _follow_position() -> Vector3:
	var offset: Vector3 = Vector3.RIGHT * 1.2 + Vector3.BACK * 1.6
	offset = offset.rotated(Vector3.UP, player.global_rotation.y)
	return player.global_position + offset

func _guard_position() -> Vector3:
	var offset: Vector3 = Vector3.BACK * 2.0
	offset = offset.rotated(Vector3.UP, player.global_rotation.y)
	return player.global_position + offset

func _play_attack_cue_if_near(target: Node3D) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _attack_cue_ready_msec:
		return
	if host.global_position.distance_to(target.global_position) > ATTACK_STOP_DISTANCE + 0.8:
		return
	_attack_cue_ready_msec = now + 1200
	_play_cue("pet_attack")

func _play_occasional_growl() -> void:
	var now: int = Time.get_ticks_msec()
	if now < _growl_ready_msec:
		return
	_growl_ready_msec = now + int(randf_range(6.0, 14.0) * 1000.0)
	_play_cue("ashpup_growl")

func _ack_cue(command_name: String) -> String:
	match command_name:
		"Attack":
			return "pet_attack_ack"
		"Guard":
			return "pet_guard_ack"
		_:
			return "pet_follow_ack"

func _emit_command_changed() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("pet_command_changed"):
		bus.emit_signal("pet_command_changed", command)

func _play_cue(cue_id: String) -> void:
	if cue_id.is_empty():
		return
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	var position: Variant = null
	if is_instance_valid(host):
		position = host.global_position
	if position is Vector3 and audio.has_method("play_3d"):
		audio.call("play_3d", cue_id, position)
	elif audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)
	elif audio.has_method("play"):
		audio.call("play", cue_id)
