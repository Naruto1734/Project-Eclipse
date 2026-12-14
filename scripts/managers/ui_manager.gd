class_name UIManager
extends RefCounted

## Small indirection so gameplay code never needs hard references to HUD widgets.
## All helpers resolve the HUD through the "hud" group and no-op safely.

static func get_hud(from_node: Node) -> Node:
	if from_node == null or not from_node.is_inside_tree():
		return null
	var tree: SceneTree = from_node.get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("hud")

static func notify(from_node: Node, text: String) -> void:
	var hud := get_hud(from_node)
	if hud != null and hud.has_method("show_notification"):
		hud.call("show_notification", text)
		return
	var bus: Node = from_node.get_node_or_null("/root/EventBus") if from_node != null else null
	if bus != null and bus.has_signal("notification"):
		bus.emit_signal("notification", text)

static func set_prompt(from_node: Node, text: String) -> void:
	var hud := get_hud(from_node)
	if hud != null and hud.has_method("set_prompt"):
		hud.call("set_prompt", text)

static func open_menu(from_node: Node, tab_index: int = 0) -> void:
	var hud := get_hud(from_node)
	if hud != null and hud.has_method("open_menu"):
		hud.call("open_menu", tab_index)

static func close_menu(from_node: Node) -> void:
	var hud := get_hud(from_node)
	if hud != null and hud.has_method("close_menu"):
		hud.call("close_menu")

static func show_fade(from_node: Node, show: bool) -> void:
	var hud := get_hud(from_node)
	if hud != null and hud.has_method("show_fade"):
		hud.call("show_fade", show)
