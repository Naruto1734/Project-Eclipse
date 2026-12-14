class_name WeaponComponent
extends Node

## Hitscan weapon component. The owning Node3D supplies muzzle, aim and ignore body.

signal weapon_changed(weapon_id: String)
signal ammo_changed(weapon_id: String, magazine: int, reserve: int)

const DEFAULT_RANGE: float = 60.0
const DEFAULT_FIRE_RATE: float = 5.0
const DEFAULT_DAMAGE: float = 10.0
const TRACER_LIFETIME: float = 0.05

var owner_node: Node3D = null
var current_weapon_id: String = ""
var weapon_data: Dictionary = {}
var magazine: int = 0
var reserve: int = 0
var fire_timer: float = 0.0
var reload_timer: float = 0.0
var is_reloading: bool = false

var _reload_timer_node: Timer = null

func _physics_process(delta: float) -> void:
	if fire_timer > 0.0:
		fire_timer = maxf(fire_timer - delta, 0.0)
	if reload_timer > 0.0:
		reload_timer = maxf(reload_timer - delta, 0.0)

func setup(owner: Node3D, weapon_id: String) -> void:
	owner_node = owner
	set_weapon(weapon_id)

func can_fire() -> bool:
	return (
		owner_node != null
		and is_instance_valid(owner_node)
		and not current_weapon_id.is_empty()
		and fire_timer <= 0.0
		and not is_reloading
		and magazine > 0
	)

func try_fire() -> bool:
	if current_weapon_id.is_empty() or not is_instance_valid(owner_node):
		return false
	if magazine <= 0:
		_play_cue("gun_dry_click")
		return false
	if is_reloading or fire_timer > 0.0:
		return false

	magazine -= 1
	fire_timer = 1.0 / maxf(float(weapon_data.get("fire_rate", DEFAULT_FIRE_RATE)), 0.01)
	_emit_ammo()
	_play_cue(_fire_cue())

	var muzzle: Variant = _owner_call("get_muzzle_position", null)
	var from: Vector3 = muzzle if muzzle is Vector3 else owner_node.global_position
	var aim: Variant = _owner_call("get_aim_direction", Vector3.FORWARD)
	var direction: Vector3 = aim if aim is Vector3 else Vector3.FORWARD
	if direction.length_squared() < 0.0001:
		direction = -owner_node.global_transform.basis.z
	direction = direction.normalized()

	var weapon_range: float = maxf(float(weapon_data.get("range", DEFAULT_RANGE)), 0.1)
	var to: Vector3 = from + direction * weapon_range
	var end_point: Vector3 = to

	var world: World3D = owner_node.get_world_3d()
	if world != null:
		var space: PhysicsDirectSpaceState3D = world.direct_space_state
		if space != null:
			var exclude: Array[RID] = []
			var ignore_body: Variant = _owner_call("get_ignore_body", null)
			if ignore_body is RID:
				exclude.append(ignore_body as RID)
			elif ignore_body is CollisionObject3D:
				exclude.append((ignore_body as CollisionObject3D).get_rid())
			var params: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, exclude)
			params.collide_with_bodies = true
			var hit: Dictionary = space.intersect_ray(params)
			if not hit.is_empty():
				var hit_position: Variant = hit.get("position", to)
				end_point = hit_position if hit_position is Vector3 else to
				_handle_hit(hit)
		else:
			_play_cue("bullet_whiz")
	else:
		_play_cue("bullet_whiz")

	_spawn_tracer(from, end_point)
	return true

func start_reload() -> bool:
	if current_weapon_id.is_empty() or is_reloading or magazine >= _magazine_size() or reserve <= 0:
		return false

	is_reloading = true
	var speed: float = float(weapon_data.get("reload_time", 1.5)) / maxf(_reload_speed(), 0.1)
	reload_timer = maxf(speed, 0.05)
	_play_cue("reload_mag_release")

	if _reload_timer_node != null and is_instance_valid(_reload_timer_node):
		_reload_timer_node.stop()
		_reload_timer_node.queue_free()
	var timer := Timer.new()
	timer.name = "ReloadTimer"
	timer.one_shot = true
	timer.wait_time = reload_timer
	timer.timeout.connect(_on_reload_finished)
	add_child(timer)
	_reload_timer_node = timer
	timer.start()
	return true

func set_weapon(weapon_id: String) -> bool:
	var id: String = weapon_id
	if id.is_empty():
		id = "pistol"

	var data: Dictionary = WeaponDatabase.get_weapon(id)
	if data.is_empty() or not _is_weapon_available(id):
		if id != "pistol":
			id = "pistol"
			data = WeaponDatabase.get_weapon(id)
	if data.is_empty():
		return false

	_cancel_reload()
	current_weapon_id = id
	weapon_data = data.duplicate(true)
	magazine = maxi(int(weapon_data.get("magazine", 0)), 0)
	reserve = maxi(_resolve_reserve(weapon_data), 0)
	fire_timer = 0.0
	reload_timer = 0.0
	is_reloading = false

	weapon_changed.emit(id)
	_emit_eventbus("weapon_changed", id)
	_emit_ammo()
	return true

func cycle_weapon(direction: int = 1) -> void:
	var available: Array[String] = []
	for key in WeaponDatabase.all_weapons().keys():
		var id: String = String(key)
		if _is_weapon_available(id):
			available.append(id)
	if available.is_empty():
		return

	available.sort_custom(func(a: String, b: String) -> bool:
		return WeaponDatabase.order(a) < WeaponDatabase.order(b)
	)

	var index: int = available.find(current_weapon_id)
	if index < 0:
		index = 0
	else:
		index = (index + direction + available.size()) % available.size()
	set_weapon(available[index])

func add_ammo(item_id: String, amount: int) -> void:
	if current_weapon_id.is_empty():
		return
	var ammo_item: String = String(weapon_data.get("ammo_item", ""))
	if ammo_item.is_empty():
		ammo_item = current_weapon_id
	var requested: String = item_id if not item_id.is_empty() else ammo_item
	if requested != ammo_item and requested != current_weapon_id:
		return

	var quantity: int = maxi(amount, 0)
	if quantity <= 0:
		quantity = _inventory_count(requested)
	if quantity <= 0:
		return
	reserve += quantity
	_emit_ammo()

func _on_reload_finished() -> void:
	_play_cue("reload_slide_rack")
	if _reload_timer_node != null and is_instance_valid(_reload_timer_node):
		_reload_timer_node.queue_free()
	_reload_timer_node = null
	is_reloading = false
	reload_timer = 0.0

	var loaded: int = mini(maxi(_magazine_size() - magazine, 0), maxi(reserve, 0))
	magazine += loaded
	reserve -= loaded
	_emit_ammo()

func _cancel_reload() -> void:
	is_reloading = false
	reload_timer = 0.0
	if _reload_timer_node != null and is_instance_valid(_reload_timer_node):
		_reload_timer_node.stop()
		_reload_timer_node.queue_free()
	_reload_timer_node = null

func _handle_hit(hit: Dictionary) -> void:
	var collider: Object = hit.get("collider", null) as Object
	var target: Node = collider as Node
	if target == null:
		_play_cue("bullet_whiz")
		return

	var weakpoint: bool = _is_weakpoint(target)
	var chitin: bool = _has_meta_flag(target, "chitin") or _meta_string(target, "surface_type") == "chitin"

	if _is_tamer_weapon():
		_play_cue("tamer_lock")
		if target.has_method("weaken"):
			target.call("weaken")
	else:
		if target.has_method("take_damage"):
			var multiplier: float = _damage_multiplier()
			var damage: float = float(weapon_data.get("damage", DEFAULT_DAMAGE)) * maxf(multiplier, 0.0)
			target.call("take_damage", damage, owner_node, weakpoint)
		if weakpoint:
			_play_cue("hit_weakpoint")
		elif chitin:
			_play_cue("hit_chitin")
		else:
			_play_cue("hit_flesh")

	var surface: String = _meta_string(target, "surface_type")
	if surface == "metal":
		_play_cue("ricochet_metal")
	elif surface == "concrete":
		_play_cue("ricochet_concrete")

func _is_weakpoint(target: Node) -> bool:
	if _has_meta_flag(target, "weakpoint"):
		return true
	if _has_meta_flag(target.get_node_or_null("Mesh"), "weakpoint"):
		return true
	for child in target.get_children():
		if child is MeshInstance3D and _has_meta_flag(child, "weakpoint"):
			return true
	return false

func _has_meta_flag(node: Node, key: String) -> bool:
	if node == null or not node.has_meta(key):
		return false
	var value: Variant = node.get_meta(key)
	if value is bool:
		return bool(value)
	if value is String:
		return not String(value).is_empty()
	return false

func _meta_string(node: Node, key: String) -> String:
	if node == null or not node.has_meta(key):
		return ""
	return String(node.get_meta(key))

func _is_tamer_weapon() -> bool:
	return (
		current_weapon_id.to_lower().contains("tamer")
		or String(weapon_data.get("type", "")).to_lower().contains("tamer")
	)

func _fire_cue() -> String:
	var cue: String = String(weapon_data.get("sound", ""))
	if not cue.is_empty():
		return cue
	var id: String = current_weapon_id.to_lower()
	if id.contains("tamer"):
		return "tamer_dart"
	match id:
		"smg":
			return "gun_smg_fire"
		"shotgun":
			return "gun_shotgun_fire"
		"ar", "assault_rifle":
			return "gun_ar_fire"
		"sniper":
			return "gun_sniper_fire"
		_:
			return "gun_pistol_fire"

func _magazine_size() -> int:
	return maxi(int(weapon_data.get("magazine", 0)), 0)

func _reload_speed() -> float:
	return maxf(_get_stat("reload_speed"), 0.1)

func _damage_multiplier() -> float:
	return maxf(_get_stat("damage_multiplier"), 0.0)

func _get_stat(stat_id: String) -> float:
	var game_state: Node = _get_game_state()
	if game_state == null or not game_state.has_method("get_stat"):
		return 1.0
	return float(game_state.call("get_stat", stat_id))

func _is_weapon_available(id: String) -> bool:
	if id == "pistol":
		return true
	var game_state: Node = _get_game_state()
	if game_state == null or not game_state.has_method("is_weapon_owned"):
		return true
	return bool(game_state.call("is_weapon_owned", id))

func _resolve_reserve(data: Dictionary) -> int:
	var fallback: int = int(data.get("reserve", 0))
	var ammo_item: String = String(data.get("ammo_item", ""))
	if ammo_item.is_empty():
		return fallback
	var game_state: Node = _get_game_state()
	if game_state == null:
		return fallback
	var inventory: Variant = game_state.get("inventory")
	if not (inventory is Dictionary):
		return fallback
	var inv: Dictionary = inventory as Dictionary
	if not inv.has(ammo_item):
		return fallback
	return maxi(int(inv[ammo_item]), 0)

func _inventory_count(item_id: String) -> int:
	var game_state: Node = _get_game_state()
	if game_state == null:
		return 0
	var inventory: Variant = game_state.get("inventory")
	if not (inventory is Dictionary):
		return 0
	var inv: Dictionary = inventory as Dictionary
	if not inv.has(item_id):
		return 0
	return maxi(int(inv[item_id]), 0)

func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")

func _owner_call(method: String, fallback: Variant) -> Variant:
	if owner_node == null or not is_instance_valid(owner_node) or not owner_node.has_method(method):
		return fallback
	return owner_node.call(method)

func _emit_ammo() -> void:
	ammo_changed.emit(current_weapon_id, magazine, reserve)
	_emit_eventbus("ammo_changed", current_weapon_id, magazine, reserve)

func _emit_eventbus(signal_name: String, arg1: Variant, arg2: Variant = null, arg3: Variant = null) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus == null or not bus.has_signal(signal_name):
		return
	match signal_name:
		"weapon_changed":
			bus.emit_signal(signal_name, arg1)
		"ammo_changed":
			bus.emit_signal(signal_name, arg1, arg2, arg3)
		_:
			pass

func _play_cue(cue_id: String) -> void:
	if cue_id.is_empty():
		return
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	if audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)
	elif audio.has_method("play"):
		audio.call("play", cue_id)

func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var segment: Vector3 = to - from
	var length: float = segment.length()
	if length < 0.01:
		return

	var box := BoxMesh.new()
	box.size = Vector3(0.02, 0.02, length)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.85, 0.5, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.7, 0.25)
	material.emission_energy_multiplier = 2.0
	box.material = material

	var tracer := MeshInstance3D.new()
	tracer.name = "WeaponTracer"
	tracer.mesh = box

	var parent: Node = null
	if owner_node != null and is_instance_valid(owner_node):
		parent = owner_node.get_parent()
	if parent == null and get_tree() != null:
		parent = get_tree().current_scene
	if parent == null:
		return

	parent.add_child(tracer)
	tracer.global_position = (from + to) * 0.5
	var up: Vector3 = Vector3.UP
	if absf(segment.normalized().y) > 0.99:
		up = Vector3.FORWARD
	if tracer.global_position.distance_squared_to(to) > 0.0001:
		tracer.look_at(to, up)

	var cleanup := Timer.new()
	cleanup.name = "TracerCleanup"
	cleanup.one_shot = true
	cleanup.wait_time = TRACER_LIFETIME
	cleanup.timeout.connect(_free_tracer.bind(tracer))
	tracer.add_child(cleanup)
	cleanup.start()

func _free_tracer(tracer: Node) -> void:
	if is_instance_valid(tracer):
		tracer.queue_free()
