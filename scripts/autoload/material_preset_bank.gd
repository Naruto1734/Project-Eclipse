extends Node

## Low/Medium/High material and texture tier bank.
##
## WorldBuilder keeps collision, surface metadata and procedural meshes; this
## bank swaps the visual material on every MeshInstance3D that carries a
## surface_type (or belongs to a wired model slot). GraphicsSettingsManager
## owns shadows/post-FX and emits settings_changed; this bank reacts to the
## same signal so tier changes stay clean on the Mobile renderer.

const SURFACE_COLORS: Dictionary = {
	"concrete": Color(0.36, 0.38, 0.40),
	"wet_asphalt": Color(0.18, 0.20, 0.24),
	"metal_grate": Color(0.42, 0.45, 0.49),
	"wood_floor": Color(0.43, 0.30, 0.20),
	"dirt_rubble": Color(0.41, 0.36, 0.30),
	"water_puddle": Color(0.19, 0.30, 0.41),
}

var _materials: Dictionary = {}
var _known_roots: Array = []

func _ready() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null:
		_connect(bus, "settings_changed", "_on_settings_changed")
		_connect(bus, "zone_loaded", "_on_zone_loaded")


func _connect(bus: Node, signal_name: String, method_name: String) -> void:
	var callback: Callable = Callable(self, method_name)
	if bus.has_signal(signal_name) and not bus.is_connected(signal_name, callback):
		bus.connect(signal_name, callback)


func _on_settings_changed() -> void:
	_reapply_all()


func _on_zone_loaded(_zone_id: String) -> void:
	_reapply_all()


func apply_to_scene(root: Node, zone_id: String = "", force: bool = false) -> void:
	if root == null:
		return
	var tier: String = _current_tier()
	var zone: String = zone_id if zone_id != "" else _current_zone()
	_apply_recursive(root, tier, zone)
	if not force:
		_remember(root)


func get_material(surface: String, tier: String = "", zone_id: String = "") -> StandardMaterial3D:
	var tier_key: String = tier if tier != "" else _current_tier()
	var zone_key: String = zone_id if zone_id != "" else _current_zone()
	var cache_key: String = "%s|%s|%s" % [tier_key, zone_key, surface]
	if _materials.has(cache_key):
		var cached: Variant = _materials[cache_key]
		if cached is StandardMaterial3D:
			return cached as StandardMaterial3D

	var manifest: Node = get_node_or_null("/root/AssetManifest")
	var material := StandardMaterial3D.new()
	material.albedo_color = SURFACE_COLORS.get(surface, Color(0.35, 0.35, 0.36))
	material.roughness = _roughness_for(surface)
	material.metallic = 0.65 if surface == "metal_grate" else 0.08

	if manifest != null and manifest.has_method("get_texture"):
		var albedo: Variant = manifest.call("get_texture", surface, tier_key, zone_key)
		if albedo is Texture2D:
			material.albedo_texture = albedo as Texture2D
		if tier_key != "low" and manifest.has_method("get_normal_texture"):
			var normal: Variant = manifest.call("get_normal_texture", surface, tier_key)
			if normal is Texture2D:
				material.normal_enabled = true
				material.normal_texture = normal as Texture2D
				material.normal_scale = 0.55 if tier_key == "medium" else 1.0
		if tier_key == "high" and manifest.has_method("get_ao_texture"):
			var ao: Variant = manifest.call("get_ao_texture", surface, tier_key)
			if ao is Texture2D:
				material.ao_enabled = true
				material.ao_texture = ao as Texture2D
				material.ao_light_affect = 0.7
			material.metallic = 0.75 if surface == "metal_grate" else 0.12
			material.roughness = clampf(material.roughness - 0.1, 0.05, 1.0)

	_materials[cache_key] = material
	return material


func report() -> Dictionary:
	var root: Node = _current_map_root()
	var tier: String = _current_tier()
	var applied: int = 0
	if root != null:
		applied = _count_material_slots(root)
	return {
		"tier": tier,
		"cached_materials": _materials.size(),
		"tracked_roots": _known_roots.size(),
		"slots_in_scene": applied,
	}


# --- internal ---------------------------------------------------------------

func _current_tier() -> String:
	var manifest: Node = get_node_or_null("/root/AssetManifest")
	if manifest != null and manifest.has_method("current_tier"):
		return String(manifest.call("current_tier"))
	return "medium"


func _current_zone() -> String:
	var router: Node = get_node_or_null("/root/ZoneRouter")
	if router != null and router.get("current_zone_id") != null:
		return String(router.get("current_zone_id"))
	return ""


func _current_map_root() -> Node:
	var router: Node = get_node_or_null("/root/ZoneRouter")
	if router != null and router.get("current_zone_node") is Node:
		return router.get("current_zone_node") as Node
	var tree: SceneTree = get_tree()
	return tree.current_scene if tree != null else null


func _apply_recursive(node: Node, tier: String, zone: String) -> void:
	if node is MeshInstance3D:
		var mesh: MeshInstance3D = node as MeshInstance3D
		var surface: String = _surface_for(mesh)
		if surface != "":
			mesh.material_override = get_material(surface, tier, zone)
			mesh.set_meta("material_tier", tier)
	for child in node.get_children():
		_apply_recursive(child, tier, zone)


func _surface_for(node: Node) -> String:
	if node.has_meta("surface_type"):
		return String(node.get_meta("surface_type"))
	var cursor: Node = node.get_parent()
	while cursor != null:
		if cursor.has_meta("asset_manifest_zone"):
			return "metal_grate"
		cursor = cursor.get_parent()
	return ""


func _count_material_slots(node: Node) -> int:
	var total: int = 0
	if node is MeshInstance3D and _surface_for(node as MeshInstance3D) != "":
		total += 1
	for child in node.get_children():
		total += _count_material_slots(child)
	return total


func _remember(root: Node) -> void:
	for ref in _known_roots:
		if ref is WeakRef and (ref as WeakRef).get_ref() == root:
			return
	_known_roots.append(weakref(root))


func _reapply_all() -> void:
	var tier: String = _current_tier()
	var zone: String = _current_zone()
	var root: Node = _current_map_root()
	if root != null:
		_apply_recursive(root, tier, zone)
	var alive: Array = []
	for ref in _known_roots:
		if not (ref is WeakRef):
			continue
		var candidate: Variant = (ref as WeakRef).get_ref()
		if candidate is Node and is_instance_valid(candidate as Node):
			alive.append(ref)
			if candidate != root:
				var node: Node = candidate as Node
				_apply_recursive(node, tier, zone)
	_known_roots = alive


func _roughness_for(surface: String) -> float:
	match surface:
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
