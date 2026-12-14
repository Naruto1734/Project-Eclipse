extends Node

## JSON persistence for GameState plus manager snapshots.
## Save payload: {version, timestamp, game, graphics, store}.

const SAVE_PATH := "user://eclipse_alpha1_save.json"
const SAVE_VERSION := 1
const MOBILE_AUTOSAVE_SECONDS := 60.0


func _ready() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("save_requested"):
		var callback: Callable = Callable(self, "save_game")
		if not bus.is_connected("save_requested", callback):
			bus.connect("save_requested", callback)

	# Predictable low-frequency autosave on mobile only; no per-frame saving.
	if OS.has_feature("mobile"):
		var timer := Timer.new()
		timer.name = "AutosaveTimer"
		timer.wait_time = MOBILE_AUTOSAVE_SECONDS
		timer.one_shot = false
		timer.autostart = true
		add_child(timer)
		timer.timeout.connect(_on_autosave_timeout)


func save_game() -> bool:
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_datetime_dict_from_system(),
		"game": _serialize("GameState", "to_dict"),
		"graphics": _serialize("GraphicsSettingsManager", "to_dict"),
		"store": _serialize("StoreManager", "to_dict"),
	}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: failed to open '%s' for writing (error %d)." % [SAVE_PATH, FileAccess.get_open_error()])
		return false

	file.store_string(JSON.stringify(payload))
	var write_error: int = file.get_error()
	file.close()
	if write_error != OK:
		push_error("SaveManager: failed to write '%s' (error %d)." % [SAVE_PATH, write_error])
		return false
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		push_error("SaveManager: no save file at '%s'." % SAVE_PATH)
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: failed to open '%s' for reading (error %d)." % [SAVE_PATH, FileAccess.get_open_error()])
		return false
	var raw: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveManager: save file '%s' is not valid JSON." % SAVE_PATH)
		return false
	var data: Dictionary = parsed as Dictionary

	var version: int = int(data.get("version", 0))
	if version != SAVE_VERSION:
		push_warning("SaveManager: save version %d differs from expected %d; attempting load anyway." % [version, SAVE_VERSION])

	var game_data: Variant = data.get("game", null)
	if typeof(game_data) != TYPE_DICTIONARY:
		push_error("SaveManager: save file has no valid 'game' data.")
		return false
	if not _deserialize("GameState", "from_dict", game_data as Dictionary):
		return false

	var graphics_data: Variant = data.get("graphics", null)
	if typeof(graphics_data) == TYPE_DICTIONARY:
		_deserialize("GraphicsSettingsManager", "from_dict", graphics_data as Dictionary)
	var store_data: Variant = data.get("store", null)
	if typeof(store_data) == TYPE_DICTIONARY:
		_deserialize("StoreManager", "from_dict", store_data as Dictionary)

	return true


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> bool:
	var absolute_path: String = ProjectSettings.globalize_path(SAVE_PATH)
	var error_code: int = DirAccess.remove_absolute(absolute_path)
	if error_code == OK:
		return true

	# Fallback for engines/platforms where the globalized path cannot be removed.
	var dir: DirAccess = DirAccess.open("user://")
	if dir != null:
		error_code = dir.remove(SAVE_PATH.get_file())
		if error_code == OK:
			return true
	push_error("SaveManager: failed to delete '%s' (error %d)." % [SAVE_PATH, error_code])
	return false


func autosave() -> void:
	save_game()


func _on_autosave_timeout() -> void:
	autosave()


func _serialize(node_name: String, method: String) -> Dictionary:
	var node: Node = get_node_or_null("/root/" + node_name)
	if node == null:
		push_error("SaveManager: autoload '%s' is unavailable." % node_name)
		return {}
	if not node.has_method(method):
		push_error("SaveManager: '%s' has no %s()." % [node_name, method])
		return {}
	var result: Variant = node.call(method)
	if typeof(result) != TYPE_DICTIONARY:
		push_error("SaveManager: '%s.%s()' did not return a Dictionary." % [node_name, method])
		return {}
	return result as Dictionary


func _deserialize(node_name: String, method: String, data: Dictionary) -> bool:
	var node: Node = get_node_or_null("/root/" + node_name)
	if node == null:
		push_error("SaveManager: autoload '%s' is unavailable." % node_name)
		return false
	if not node.has_method(method):
		push_error("SaveManager: '%s' has no %s()." % [node_name, method])
		return false
	node.call(method, data)
	return true
