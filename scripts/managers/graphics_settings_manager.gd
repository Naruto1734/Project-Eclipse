extends Node

## Runtime graphics quality presets. Applied at startup, on zone load, and
## whenever the preset changes. All runtime property writes are guarded so the
## manager keeps working when a scene omits an optional node/property.

enum Preset { LOW, MEDIUM, HIGH }

const PRESET_NAMES := ["Low", "Medium", "High"]
const DEFAULT_PRESET: int = Preset.MEDIUM
const PRESETS: Dictionary = {
	Preset.LOW: {
		"texture_target_size": 256,
		"scaling_3d_scale": 0.65,
		"msaa": 0,
		"shadows": false,
		"baked_ao": false,
		"bloom": false,
		"fog": false,
		"draw_distance": 55.0,
		"debris_density": 0.35,
		"normal_maps_on_key": false,
		"texture_tier": "low",
		"shadow_filter": 0,
		"glow_intensity": 0.0,
		"fog_density": 0.008,
	},
	Preset.MEDIUM: {
		"texture_target_size": 512,
		"scaling_3d_scale": 0.85,
		"msaa": 0,
		"shadows": true,
		"baked_ao": true,
		"bloom": false,
		"fog": true,
		"draw_distance": 90.0,
		"debris_density": 0.7,
		"normal_maps_on_key": true,
		"texture_tier": "medium",
		"shadow_filter": 1,
		"glow_intensity": 0.22,
		"fog_density": 0.012,
	},
	Preset.HIGH: {
		"texture_target_size": 2048,
		"scaling_3d_scale": 1.0,
		"msaa": 2,
		"shadows": true,
		"baked_ao": true,
		"bloom": true,
		"fog": true,
		"draw_distance": 150.0,
		"debris_density": 1.0,
		"normal_maps_on_key": true,
		"texture_tier": "high",
		"shadow_filter": 2,
		"glow_intensity": 0.45,
		"fog_density": 0.016,
	},
}

# Mirrors SaveManager.SAVE_PATH so settings can be restored before SaveManager
# is ready. SaveManager.load_game() applies the same data again later.
const _SAVE_PATH := "user://eclipse_alpha1_save.json"

var current_preset: int = DEFAULT_PRESET


func _ready() -> void:
	_connect_event("zone_loaded", "_on_zone_loaded")
	var saved: Dictionary = _read_saved_graphics()
	if saved.has("preset") or saved.has("name"):
		from_dict(saved)
	else:
		apply_preset(current_preset)


func set_preset_by_name(preset_name: String) -> void:
	var index: int = _parse_preset_name(preset_name)
	if index >= 0:
		apply_preset(index)


func get_preset_name() -> String:
	if current_preset >= 0 and current_preset < PRESET_NAMES.size():
		return String(PRESET_NAMES[current_preset])
	return String(PRESET_NAMES[DEFAULT_PRESET])


func apply_preset(preset: int) -> void:
	var index: int = preset
	if index < 0 or index >= PRESET_NAMES.size():
		index = DEFAULT_PRESET
	current_preset = index
	_apply_to_scene(index)
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("settings_changed"):
		bus.emit_signal("settings_changed")


func cycle_preset() -> void:
	apply_preset((current_preset + 1) % PRESET_NAMES.size())


func get_preset_report() -> Dictionary:
	var report: Dictionary = _config_for(current_preset).duplicate(true)
	report["preset"] = current_preset
	report["name"] = get_preset_name()
	return report


func to_dict() -> Dictionary:
	return {"preset": current_preset, "name": get_preset_name()}


func from_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	var index: int = _resolve_preset(data)
	if index >= 0:
		apply_preset(index)


# --- internal ---------------------------------------------------------------

func _config_for(index: int) -> Dictionary:
	var value: Variant = PRESETS.get(index, null)
	if typeof(value) == TYPE_DICTIONARY:
		return value as Dictionary
	return PRESETS[DEFAULT_PRESET] as Dictionary


func _parse_preset_name(preset_name: String) -> int:
	var value: String = preset_name.strip_edges().to_lower()
	if value == "low" or value == "0":
		return Preset.LOW
	if value == "medium" or value == "1" or value == "med":
		return Preset.MEDIUM
	if value == "high" or value == "2":
		return Preset.HIGH
	return -1


func _resolve_preset(data: Dictionary) -> int:
	if data.has("preset"):
		var value: Variant = data["preset"]
		if typeof(value) == TYPE_STRING:
			return _parse_preset_name(String(value))
		if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			var index: int = int(value)
			if index >= 0 and index < PRESET_NAMES.size():
				return index
			return -1
	if data.has("name"):
		var value: Variant = data["name"]
		if typeof(value) == TYPE_STRING:
			return _parse_preset_name(String(value))
	return -1


func _connect_event(signal_name: String, method_name: String) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus == null or not bus.has_signal(signal_name):
		return
	var callback: Callable = Callable(self, method_name)
	if not bus.is_connected(signal_name, callback):
		bus.connect(signal_name, callback)


func _on_zone_loaded(_zone_id: String) -> void:
	# Newly loaded maps need the current preset re-applied to their own nodes.
	_apply_to_scene(current_preset)


func _apply_to_scene(index: int) -> void:
	var cfg: Dictionary = _config_for(index)

	var tree: SceneTree = get_tree()
	var root: Node = tree.root if tree != null else null
	if root != null:
		if _has_property(root, "scaling_3d_mode"):
			root.set("scaling_3d_mode", Viewport.SCALING_3D_MODE_BILINEAR)
		if _has_property(root, "scaling_3d_scale"):
			root.set("scaling_3d_scale", float(cfg.get("scaling_3d_scale", 1.0)))
		if _has_property(root, "msaa_3d"):
			root.set("msaa_3d", int(cfg.get("msaa", 0)))

	# MSAA is project-level in Godot 4; update the in-memory setting as well so
	# the report and any later viewport creation stay consistent.
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", int(cfg.get("msaa", 0)))

	var map_root: Node = null
	var zone_id: String = ""
	var router: Node = get_node_or_null("/root/ZoneRouter")
	if router != null and _has_property(router, "current_zone_node"):
		var candidate: Variant = router.get("current_zone_node")
		if candidate is Node:
			map_root = candidate as Node
		if router.get("current_zone_id") != null:
			zone_id = String(router.get("current_zone_id"))
	if map_root == null and tree != null:
		map_root = tree.current_scene
	if map_root == null:
		return

	var environments: Array[Node] = []
	_collect_nodes(map_root, "WorldEnvironment", environments)
	for node in environments:
		var world_env: WorldEnvironment = node as WorldEnvironment
		var env: Environment = world_env.environment
		if env == null:
			env = Environment.new()
			world_env.environment = env
		var bloom: bool = bool(cfg.get("bloom", false))
		_set_property(env, "glow_enabled", bloom)
		_set_property(env, "fog_enabled", bool(cfg.get("fog", false)))
		if bloom:
			_set_property(env, "glow_intensity", float(cfg.get("glow_intensity", 0.3)))
		if bool(cfg.get("fog", false)):
			_set_property(env, "fog_density", float(cfg.get("fog_density", 0.012)))

	var lights: Array[Node] = []
	_collect_nodes(map_root, "DirectionalLight3D", lights)
	for node in lights:
		_set_property(node, "shadow_enabled", bool(cfg.get("shadows", false)))
		_set_property(node, "shadow_filter", int(cfg.get("shadow_filter", 1)))
		var baked: bool = bool(cfg.get("baked_ao", false))
		if _has_property(node, "shadow_bake"):
			_set_property(node, "shadow_bake", baked)
		elif _has_property(node, "shadow_bake_mode"):
			_set_property(node, "shadow_bake_mode", 1 if baked else 0)

	var cameras: Array[Node] = []
	_collect_nodes(map_root, "Camera3D", cameras)
	for node in cameras:
		_set_property(node, "far", float(cfg.get("draw_distance", 150.0)))

	# Texture/material tier is swapped here, in lockstep with shadow/post-FX.
	var bank: Node = get_node_or_null("/root/MaterialPresetBank")
	if bank != null and bank.has_method("apply_to_scene"):
		bank.call("apply_to_scene", map_root, zone_id, true)


func _collect_nodes(node: Node, class_id: String, output: Array[Node]) -> void:
	if node == null:
		return
	if node.is_class(class_id):
		output.append(node)
	for child in node.get_children():
		_collect_nodes(child, class_id, output)


func _set_property(target: Object, property: String, value: Variant) -> void:
	if _has_property(target, property):
		target.set(property, value)


func _has_property(target: Object, property: String) -> bool:
	if target == null:
		return false
	for info in target.get_property_list():
		if typeof(info) == TYPE_DICTIONARY:
			if String((info as Dictionary).get("name", "")) == property:
				return true
	return false


func _read_saved_graphics() -> Dictionary:
	if not FileAccess.file_exists(_SAVE_PATH):
		return {}
	var file: FileAccess = FileAccess.open(_SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var raw: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed as Dictionary
	var graphics: Variant = data.get("graphics", null)
	if typeof(graphics) == TYPE_DICTIONARY:
		return graphics as Dictionary
	return {}
