extends Node

const ZONE_SCENES := {
	"Subway_SafeHouse": "res://scenes/maps/subway_safe_house.tscn",
	"Ashfall_Outskirts": "res://scenes/maps/ashfall_outskirts.tscn",
	"District_1_Ruins": "res://scenes/maps/district_1_ruins.tscn",
	"Lab_Checkpoint_Arena": "res://scenes/maps/lab_checkpoint_arena.tscn",
}

var current_zone_id: String = ""
var current_zone_node: Node = null
var is_transitioning: bool = false

func goto_zone(zone_id: String, spawn_tag: String = "") -> void:
	if is_transitioning:
		return
	var scene_path: String = get_zone_scene_path(zone_id)
	if scene_path == "":
		push_error("ZoneRouter.goto_zone: unknown zone_id '%s'" % zone_id)
		_notify("Zone unavailable: %s" % zone_id)
		return
	if not ResourceLoader.exists(scene_path):
		push_error("ZoneRouter.goto_zone: missing scene path '%s' for zone '%s'" % [scene_path, zone_id])
		_notify("Missing map: %s" % zone_id)
		return

	is_transitioning = true
	EventBus.zone_transition_started.emit(zone_id)

	_stop_zone_audio(zone_id)
	_play_transition_cue()

	var hud: Node = _find_hud()
	if hud != null and hud.has_method("show_fade"):
		hud.call("show_fade", true)

	await _await_one_frame()

	_free_current_zone()
	await _await_one_frame()

	var packed: Resource = load(scene_path)
	if packed == null or not (packed is PackedScene):
		push_error("ZoneRouter.goto_zone: failed to load PackedScene '%s'" % scene_path)
		_notify("Failed to load map: %s" % zone_id)
		if hud != null and hud.has_method("show_fade"):
			hud.call("show_fade", false)
		is_transitioning = false
		return

	var instance: Node = (packed as PackedScene).instantiate()
	if instance == null:
		push_error("ZoneRouter.goto_zone: failed to instantiate '%s'" % scene_path)
		_notify("Failed to start map: %s" % zone_id)
		if hud != null and hud.has_method("show_fade"):
			hud.call("show_fade", false)
		is_transitioning = false
		return

	var map_root: Node = _get_or_create_map_root()
	map_root.add_child(instance)
	current_zone_node = instance
	current_zone_id = zone_id

	if GameState != null:
		GameState.current_zone = zone_id

	if instance.has_method("setup"):
		instance.call("setup", spawn_tag)

	EventBus.zone_loaded.emit(zone_id)

	# Allow one frame for scene setup before fading out.
	await _await_one_frame()
	hud = _find_hud()
	if hud != null and hud.has_method("show_fade"):
		hud.call("show_fade", false)

	is_transitioning = false

func reload_zone() -> void:
	if current_zone_id == "":
		push_error("ZoneRouter.reload_zone: no current zone to reload")
		return
	goto_zone(current_zone_id)

func get_zone_scene_path(zone_id: String) -> String:
	return str(ZONE_SCENES.get(zone_id, ""))

func _get_or_create_map_root() -> Node:
	var root: Node = get_tree().root if get_tree() != null else null
	if root == null:
		return self
	var existing: Node = root.get_node_or_null("MapRoot")
	if existing != null:
		return existing
	var map_root: Node = Node.new()
	map_root.name = "MapRoot"
	root.add_child(map_root)
	return map_root

func _free_current_zone() -> void:
	if current_zone_node == null:
		return
	if not is_instance_valid(current_zone_node):
		current_zone_node = null
		return
	# Never free autoloads.
	if current_zone_node == get_tree().root:
		current_zone_node = null
		return
	var parent_node: Node = current_zone_node.get_parent()
	if parent_node != null:
		# Extra guard: do not remove autoload-like root singletons.
		if parent_node == get_tree().root and _is_autoload_node(current_zone_node):
			current_zone_node = null
			return
	current_zone_node.queue_free()
	current_zone_node = null

func _is_autoload_node(node: Node) -> bool:
	if node == null or get_tree() == null or get_tree().root == null:
		return false
	# Autoloads are direct children of /root with names matching registered singletons.
	# We avoid freeing any direct /root child that is not our MapRoot and not the current map container.
	for child in get_tree().root.get_children():
		if child == node:
			# Treat unknown direct root children as protected except MapRoot and known map nodes.
			if node.name == "MapRoot":
				return false
			# If it's the active zone node we created under root previously, allow freeing.
			if node == current_zone_node:
				return false
			# If node is in a known autoload name set from project, protect.
			var autoload_names: Array[String] = [
				"EventBus", "GameState", "AssetManifest", "AssetPackLoader",
				"MaterialPresetBank", "AudioDatabase", "AudioManager",
				"GraphicsSettingsManager", "StoreManager", "SaveManager",
				"InputRouter", "ZoneRouter"
			]
			if autoload_names.has(node.name):
				return true
	return false

func _stop_zone_audio(zone_id: String) -> void:
	var audio_manager: Node = _get_autoload("AudioManager")
	if audio_manager == null:
		return
	if audio_manager.has_method("stop_ambience"):
		audio_manager.call("stop_ambience")
	if audio_manager.has_method("stop_all_3d_sources"):
		audio_manager.call("stop_all_3d_sources")
	# Stop music when transitioning between zones; next zone/map can start its own.
	if audio_manager.has_method("stop_music"):
		audio_manager.call("stop_music", 0.5)
	# zone_id kept for potential future routing decisions.
	if zone_id == "":
		return

func _play_transition_cue() -> void:
	var audio_manager: Node = _get_autoload("AudioManager")
	if audio_manager == null:
		return
	if audio_manager.has_method("play_2d"):
		audio_manager.call("play_2d", "zone_transition")
	elif audio_manager.has_method("play"):
		audio_manager.call("play", "zone_transition")

func _find_hud() -> Node:
	if get_tree() == null:
		return null
	var nodes: Array[Node] = get_tree().get_nodes_in_group("hud")
	if nodes.is_empty():
		return null
	return nodes[0]

func _notify(text: String) -> void:
	EventBus.notification.emit(text)

func _await_one_frame() -> void:
	if get_tree() == null:
		return
	await get_tree().process_frame

func _get_autoload(autoload_name: String) -> Node:
	if get_tree() == null or get_tree().root == null:
		return null
	var node: Node = get_tree().root.get_node_or_null(autoload_name)
	return node
