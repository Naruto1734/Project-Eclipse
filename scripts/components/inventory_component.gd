class_name InventoryComponent
extends Node

## Small inventory component. Local by default, optionally mirroring GameState.

@export var use_global_state: bool = false

var items: Dictionary = {}

func _ready() -> void:
	if use_global_state:
		_sync_from_global()

func add_item(item_id: String, amount: int = 1) -> int:
	if item_id.is_empty() or amount <= 0:
		return 0

	if use_global_state:
		var game_state: Node = _get_game_state()
		if game_state != null and game_state.has_method("add_item"):
			var accepted: bool = bool(game_state.call("add_item", item_id, amount))
			var added: int = amount if accepted else 0
			_sync_from_global()
			_emit_changed(item_id, added)
			return added

	var stack_limit: int = _stack_limit(item_id)
	var owned: int = maxi(int(items.get(item_id, 0)), 0)
	var added_local: int = mini(amount, maxi(stack_limit - owned, 0))
	if added_local <= 0:
		return 0
	items[item_id] = owned + added_local
	_emit_changed(item_id, added_local)
	return added_local

func remove_item(item_id: String, amount: int = 1) -> bool:
	if item_id.is_empty() or amount <= 0:
		return false

	if use_global_state:
		var game_state: Node = _get_game_state()
		if game_state != null and game_state.has_method("remove_item"):
			var removed: bool = bool(game_state.call("remove_item", item_id, amount))
			if removed:
				_sync_from_global()
				_emit_changed(item_id, -amount)
			return removed

	var owned: int = maxi(int(items.get(item_id, 0)), 0)
	if owned < amount:
		return false
	var left: int = owned - amount
	if left <= 0:
		items.erase(item_id)
	else:
		items[item_id] = left
	_emit_changed(item_id, -amount)
	return true

func has_item(item_id: String, amount: int = 1) -> bool:
	if item_id.is_empty():
		return false
	if amount <= 0:
		return true

	if use_global_state:
		var game_state: Node = _get_game_state()
		if game_state != null and game_state.has_method("has_item"):
			return bool(game_state.call("has_item", item_id, amount))
		return false

	return int(items.get(item_id, 0)) >= amount

func to_dict() -> Dictionary:
	if use_global_state:
		_sync_from_global()
	return items.duplicate(true)

func from_dict(data: Dictionary) -> void:
	items.clear()
	for key in data.keys():
		var item_id: String = String(key)
		var count: int = maxi(int(data[key]), 0)
		if count > 0:
			items[item_id] = count

	if use_global_state:
		var game_state: Node = _get_game_state()
		if game_state != null:
			game_state.set("inventory", items.duplicate(true))
	_emit_plain_changed()

func _stack_limit(item_id: String) -> int:
	var data: Dictionary = ItemDatabase.get_item(item_id)
	var limit: int = int(data.get("stack", 99))
	return maxi(limit, 1)

func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")

func _sync_from_global() -> void:
	var game_state: Node = _get_game_state()
	if game_state == null:
		return
	var inventory: Variant = game_state.get("inventory")
	if not (inventory is Dictionary):
		return
	items.clear()
	for key in (inventory as Dictionary).keys():
		items[String(key)] = maxi(int((inventory as Dictionary)[key]), 0)

func _emit_changed(item_id: String, delta: int) -> void:
	_emit_plain_changed()
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus == null:
		return
	if delta > 0 and bus.has_signal("item_picked_up"):
		bus.emit_signal("item_picked_up", item_id, delta)

func _emit_plain_changed() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("inventory_changed"):
		bus.emit_signal("inventory_changed")
