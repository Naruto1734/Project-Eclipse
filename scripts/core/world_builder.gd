class_name WorldBuilder
extends Node

static func make_material(color: Color, metallic: float = 0.0, roughness: float = 0.8, emission: Color = Color.BLACK) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = clampf(metallic, 0.0, 1.0)
	material.roughness = clampf(roughness, 0.0, 1.0)
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 1.0
	else:
		material.emission_enabled = false
	return material

static func create_box(parent: Node, name: String, size: Vector3, pos: Vector3, color: Color, collide: bool = true, surface_type: String = "concrete", rotation_degrees: Vector3 = Vector3.ZERO) -> Node3D:
	var body: Node3D
	if collide:
		var static_body: StaticBody3D = StaticBody3D.new()
		body = static_body
	else:
		body = Node3D.new()
	body.name = name
	body.position = pos
	body.rotation_degrees = rotation_degrees
	body.set_meta("surface_type", surface_type)
	parent.add_child(body)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = make_material(color, _metallic_for_surface(surface_type), _roughness_for_surface(surface_type))
	mesh_instance.set_meta("surface_type", surface_type)
	body.add_child(mesh_instance)

	if collide:
		var collision_shape: CollisionShape3D = CollisionShape3D.new()
		collision_shape.name = "Shape"
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		collision_shape.shape = shape
		body.add_child(collision_shape)

	return body

static func create_cylinder(parent: Node, name: String, radius: float, height: float, pos: Vector3, color: Color, collide: bool = true, surface_type: String = "concrete") -> Node3D:
	var body: Node3D
	if collide:
		var static_body: StaticBody3D = StaticBody3D.new()
		body = static_body
	else:
		body = Node3D.new()
	body.name = name
	body.position = pos
	body.set_meta("surface_type", surface_type)
	parent.add_child(body)

	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	var cylinder_mesh: CylinderMesh = CylinderMesh.new()
	cylinder_mesh.top_radius = radius
	cylinder_mesh.bottom_radius = radius
	cylinder_mesh.height = height
	cylinder_mesh.radial_segments = 16
	mesh_instance.mesh = cylinder_mesh
	mesh_instance.material_override = make_material(color, _metallic_for_surface(surface_type), _roughness_for_surface(surface_type))
	mesh_instance.set_meta("surface_type", surface_type)
	body.add_child(mesh_instance)

	if collide:
		var collision_shape: CollisionShape3D = CollisionShape3D.new()
		collision_shape.name = "Shape"
		var shape: CylinderShape3D = CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision_shape.shape = shape
		body.add_child(collision_shape)

	return body

static func create_room(parent: Node, name: String, size: Vector3, center: Vector3, color: Color, surface_type: String = "concrete") -> Node3D:
	var room_root: Node3D = Node3D.new()
	room_root.name = name
	room_root.position = center
	parent.add_child(room_root)

	var wall_thickness: float = 0.35
	var half_x: float = size.x * 0.5
	var half_y: float = size.y * 0.5
	var half_z: float = size.z * 0.5

	# Floor
	create_box(room_root, "Floor", Vector3(size.x, wall_thickness, size.z), Vector3(0.0, -half_y + wall_thickness * 0.5, 0.0), color.darkened(0.15), true, surface_type)
	# Ceiling
	create_box(room_root, "Ceiling", Vector3(size.x, wall_thickness, size.z), Vector3(0.0, half_y - wall_thickness * 0.5, 0.0), color.darkened(0.25), true, surface_type)
	# Back wall (-Z)
	create_box(room_root, "WallBack", Vector3(size.x, size.y, wall_thickness), Vector3(0.0, 0.0, -half_z + wall_thickness * 0.5), color, true, surface_type)
	# Front wall (+Z)
	create_box(room_root, "WallFront", Vector3(size.x, size.y, wall_thickness), Vector3(0.0, 0.0, half_z - wall_thickness * 0.5), color, true, surface_type)
	# Left wall (-X)
	create_box(room_root, "WallLeft", Vector3(wall_thickness, size.y, size.z), Vector3(-half_x + wall_thickness * 0.5, 0.0, 0.0), color.darkened(0.05), true, surface_type)
	# Right wall (+X)
	create_box(room_root, "WallRight", Vector3(wall_thickness, size.y, size.z), Vector3(half_x - wall_thickness * 0.5, 0.0, 0.0), color.darkened(0.05), true, surface_type)

	return room_root

static func create_light(parent: Node, name: String, pos: Vector3, color: Color, energy: float, range: float = 0.0) -> Node3D:
	var lower_name: String = name.to_lower()
	if lower_name.contains("sun"):
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.name = name
		sun.position = pos
		sun.light_color = color
		sun.light_energy = energy
		sun.shadow_enabled = true
		if "shadow_blur" in sun:
			sun.shadow_blur = 0.8
		sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
		parent.add_child(sun)
		return sun

	var omni: OmniLight3D = OmniLight3D.new()
	omni.name = name
	omni.position = pos
	omni.light_color = color
	omni.light_energy = energy
	omni.shadow_enabled = false
	if range > 0.0:
		omni.omni_range = range
	else:
		omni.omni_range = 10.0
	if "omni_attenuation" in omni:
		omni.omni_attenuation = 1.2
	parent.add_child(omni)
	return omni

static func create_environment(parent: Node, zone_id: String) -> WorldEnvironment:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env: Environment = Environment.new()

	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR

	# Defaults (moody baseline)
	var bg_color: Color = Color(0.08, 0.09, 0.11, 1.0)
	var ambient_color: Color = Color(0.35, 0.4, 0.5, 1.0)
	var ambient_energy: float = 0.45
	var fog_color: Color = Color(0.18, 0.2, 0.24, 1.0)
	var fog_density: float = 0.012
	var fog_energy: float = 0.8
	var glow_intensity: float = 0.35
	var tonemap_exposure: float = 1.0

	match zone_id:
		"Subway_SafeHouse":
			bg_color = Color(0.05, 0.07, 0.1, 1.0)
			ambient_color = Color(0.45, 0.52, 0.62, 1.0)
			ambient_energy = 0.35
			fog_color = Color(0.16, 0.2, 0.28, 1.0)
			fog_density = 0.018
			fog_energy = 0.9
			glow_intensity = 0.25
			tonemap_exposure = 0.95
		"Ashfall_Outskirts":
			bg_color = Color(0.1, 0.11, 0.13, 1.0)
			ambient_color = Color(0.5, 0.54, 0.6, 1.0)
			ambient_energy = 0.55
			fog_color = Color(0.36, 0.38, 0.42, 1.0)
			fog_density = 0.01
			fog_energy = 0.7
			glow_intensity = 0.3
			tonemap_exposure = 1.05
		"District_1_Ruins":
			bg_color = Color(0.07, 0.06, 0.07, 1.0)
			ambient_color = Color(0.55, 0.42, 0.34, 1.0)
			ambient_energy = 0.32
			fog_color = Color(0.2, 0.16, 0.14, 1.0)
			fog_density = 0.015
			fog_energy = 0.85
			glow_intensity = 0.4
			tonemap_exposure = 0.95
		"Lab_Checkpoint_Arena":
			bg_color = Color(0.08, 0.03, 0.1, 1.0)
			ambient_color = Color(0.6, 0.3, 0.45, 1.0)
			ambient_energy = 0.28
			fog_color = Color(0.18, 0.06, 0.16, 1.0)
			fog_density = 0.02
			fog_energy = 1.0
			glow_intensity = 0.55
			tonemap_exposure = 1.0
		_:
			pass

	env.background_color = bg_color
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy

	# Fog (safe checks for Godot version differences)
	if "fog_enabled" in env:
		env.fog_enabled = true
	if "fog_light_color" in env:
		env.fog_light_color = fog_color
	if "fog_density" in env:
		env.fog_density = fog_density
	if "fog_light_energy" in env:
		env.fog_light_energy = fog_energy
	if "fog_aerial_perspective" in env:
		env.fog_aerial_perspective = 0.15

	# Tonemap
	if "tonemap_mode" in env:
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if "tonemap_exposure" in env:
		env.tonemap_exposure = tonemap_exposure
	if "tonemap_white" in env:
		env.tonemap_white = 1.05

	# Glow (subtle, tuned for high-ish look; presets may adjust later)
	if "glow_enabled" in env:
		env.glow_enabled = true
	if "glow_intensity" in env:
		env.glow_intensity = glow_intensity
	if "glow_strength" in env:
		env.glow_strength = 0.85
	if "glow_bloom" in env:
		env.glow_bloom = 0.08
	if "glow_hdr_threshold" in env:
		env.glow_hdr_threshold = 1.0

	# SSAO/SSIL/SDFGI are left conservative/off for mobile baseline; presets can enable.
	if "ssao_enabled" in env:
		env.ssao_enabled = false
	if "ssil_enabled" in env:
		env.ssil_enabled = false
	if "sdfgi_enabled" in env:
		env.sdfgi_enabled = false
	if "volumetric_fog_enabled" in env:
		env.volumetric_fog_enabled = false

	world_env.environment = env
	parent.add_child(world_env)
	return world_env

static func create_ramp(parent: Node, name: String, size: Vector3, pos: Vector3, tilt_degrees: float, color: Color, surface_type: String = "concrete") -> Node3D:
	return create_box(parent, name, size, pos, color, true, surface_type, Vector3(tilt_degrees, 0.0, 0.0))

static func create_debris(parent: Node, name: String, center: Vector3, count: int, radius: float, colors: Array) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = name
	root.position = center
	parent.add_child(root)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = _stable_seed(name, center, count, radius)

	var safe_count: int = maxi(0, count)
	for i in range(safe_count):
		var angle: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(0.0, maxf(0.1, radius))
		var offset: Vector3 = Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		var size: Vector3 = Vector3(
			rng.randf_range(0.2, 1.2),
			rng.randf_range(0.15, 0.8),
			rng.randf_range(0.2, 1.2)
		)
		var y_pos: float = size.y * 0.5
		var color: Color = Color(0.35, 0.33, 0.32, 1.0)
		if not colors.is_empty():
			var color_index: int = int(rng.randi() % colors.size())
			var picked: Variant = colors[color_index]
			if picked is Color:
				color = picked
			elif picked is String:
				color = Color.from_string(str(picked), color)
		var piece_name: String = "Debris_%02d" % i
		var rot: Vector3 = Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		var piece: Node3D = create_box(root, piece_name, size, offset + Vector3(0.0, y_pos, 0.0), color, true, "dirt_rubble", rot)
		# Slight visual variation
		var mesh: Node = piece.get_node_or_null("Mesh")
		if mesh is MeshInstance3D:
			var mi: MeshInstance3D = mesh as MeshInstance3D
			if mi.material_override is StandardMaterial3D:
				var mat: StandardMaterial3D = (mi.material_override as StandardMaterial3D).duplicate()
				mat.roughness = clampf(mat.roughness + rng.randf_range(-0.1, 0.1), 0.2, 1.0)
				mi.material_override = mat

	return root

static func _metallic_for_surface(surface_type: String) -> float:
	match surface_type:
		"metal_grate":
			return 0.65
		"wet_asphalt":
			return 0.1
		"wood_floor":
			return 0.05
		_:
			return 0.08

static func _roughness_for_surface(surface_type: String) -> float:
	match surface_type:
		"metal_grate":
			return 0.45
		"wet_asphalt":
			return 0.55
		"wood_floor":
			return 0.7
		"water_puddle":
			return 0.2
		"dirt_rubble":
			return 0.95
		_:
			return 0.85

static func _stable_seed(name: String, center: Vector3, count: int, radius: float) -> int:
	var seed_text: String = "%s|%0.2f|%0.2f|%0.2f|%d|%0.2f" % [name, center.x, center.y, center.z, count, radius]
	return int(hash(seed_text) & 0x7fffffff)
