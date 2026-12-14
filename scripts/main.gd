extends Node

const HUD_SCRIPT := preload("res://scripts/ui/hud.gd")
const TITLE_SCRIPT := preload("res://scripts/ui/title_screen.gd")

func _ready() -> void:
	_ensure_map_root()

	var hud := HUD_SCRIPT.new()
	hud.name = "HUD"
	add_child(hud)

	var title := TITLE_SCRIPT.new()
	title.name = "TitleScreen"
	add_child(title)

func _ensure_map_root() -> void:
	var root := get_tree().root
	if root.get_node_or_null("MapRoot") != null:
		return
	var map_root := Node.new()
	map_root.name = "MapRoot"
	root.add_child.call_deferred(map_root)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		EventBus.save_requested.emit()
