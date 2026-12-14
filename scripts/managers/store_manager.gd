extends Node

## Custom, ad-free store. Billing is simulated in sandbox mode; a native
## billing plugin may replace initialize_billing() / purchase confirmation.
## No ad SDK or reward-callback code is used anywhere in this subsystem.

var sandbox_mode: bool = true
var owned_products: Array[String] = []


func initialize_billing() -> void:
	# Sandbox mode intentionally does nothing. A plugin hook is used only when
	# sandbox_mode has been disabled by the platform integration.
	if sandbox_mode:
		return
	var plugin: Node = get_node_or_null("/root/BillingPlugin")
	if plugin != null and plugin.has_method("initialize"):
		plugin.call("initialize")


func get_products() -> Array:
	var result: Array = []
	for product in ProductDatabase.all_products().values():
		if typeof(product) == TYPE_DICTIONARY:
			result.append((product as Dictionary).duplicate(true))
	return result


func get_product(product_id: String) -> Dictionary:
	return ProductDatabase.get_product(product_id)


func purchase(product_id: String) -> bool:
	var product: Dictionary = get_product(product_id)
	if product.is_empty():
		_play_cue("ui_error")
		_notify("Unknown product: %s" % product_id)
		return false
	if is_owned(product_id):
		_notify("Already owned: %s" % String(product.get("name", product_id)))
		return false
	if not _confirm_billing(product_id):
		_play_cue("ui_error")
		_notify("Purchase could not be confirmed.")
		return false

	var price: int = int(product.get("price", 0))
	var currency: String = String(product.get("currency", "credits"))
	if price > 0 and not _spend_currency(currency, price):
		_play_cue("ui_error")
		_notify("Insufficient %s" % currency)
		return false

	grant_product(product_id)
	if not owned_products.has(product_id):
		owned_products.append(product_id)

	_emit("purchase_completed", [product_id])
	_notify("Purchased: %s" % String(product.get("name", product_id)))
	_play_cue("ui_purchase_confirm")
	_emit("save_requested", [])
	return true


func is_owned(product_id: String) -> bool:
	return owned_products.has(product_id)


func grant_product(product_id: String) -> void:
	var product: Dictionary = get_product(product_id)
	if product.is_empty():
		return
	var state: Node = get_node_or_null("/root/GameState")
	if state == null:
		push_error("StoreManager: GameState unavailable; cannot grant '%s'." % product_id)
		return

	var grants: Dictionary = _as_dict(product.get("grants", {}))

	var items: Dictionary = _as_dict(grants.get("items", {}))
	for item_id in items.keys():
		if state.has_method("add_item"):
			state.call("add_item", String(item_id), int(items[item_id]))

	var currency: Dictionary = _as_dict(grants.get("currency", {}))
	for kind in currency.keys():
		if state.has_method("add_currency"):
			state.call("add_currency", String(kind), int(currency[kind]))

	for weapon_id in _as_array(grants.get("weapons", [])):
		if state.has_method("unlock_weapon"):
			state.call("unlock_weapon", String(weapon_id))

	var flags: Array = _as_array(grants.get("flags", [])).duplicate()
	for flag in _as_array(product.get("flags", [])):
		if not flags.has(flag):
			flags.append(flag)
	for flag in flags:
		if state.has_method("set_flag"):
			state.call("set_flag", String(flag), true)

	_apply_gear(state, grants.get("gear", null))

	for unlock in _as_array(grants.get("unlocks", [])):
		if state.has_method("set_flag"):
			state.call("set_flag", "unlock_" + String(unlock), true)


func to_dict() -> Dictionary:
	return {
		"owned": owned_products.duplicate(),
		"sandbox_mode": sandbox_mode,
	}


func from_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	if data.has("sandbox_mode"):
		sandbox_mode = bool(data["sandbox_mode"])

	var stored: Variant = data.get("owned", null)
	if stored == null:
		stored = data.get("owned_products", null)
	if typeof(stored) == TYPE_ARRAY:
		owned_products.clear()
		for value in stored as Array:
			var product_id: String = String(value)
			if not product_id.is_empty() and not owned_products.has(product_id):
				owned_products.append(product_id)


# --- internal ---------------------------------------------------------------

func _confirm_billing(product_id: String) -> bool:
	if sandbox_mode:
		return true
	var plugin: Node = get_node_or_null("/root/BillingPlugin")
	if plugin != null and plugin.has_method("confirm_purchase"):
		return bool(plugin.call("confirm_purchase", product_id))
	return true


func _spend_currency(kind: String, amount: int) -> bool:
	var state: Node = get_node_or_null("/root/GameState")
	if state == null or not state.has_method("spend_currency"):
		push_error("StoreManager: GameState.spend_currency unavailable.")
		return false
	return bool(state.call("spend_currency", kind, amount))


func _apply_gear(state: Node, gear: Variant) -> void:
	if gear == null:
		return
	if typeof(gear) == TYPE_DICTIONARY:
		_apply_gear_entry(state, gear as Dictionary)
	elif typeof(gear) == TYPE_ARRAY:
		for entry in gear as Array:
			if typeof(entry) == TYPE_DICTIONARY:
				_apply_gear_entry(state, entry as Dictionary)


func _apply_gear_entry(state: Node, entry: Dictionary) -> void:
	if not state.has_method("equip_gear"):
		return
	var slot: String = String(entry.get("slot", ""))
	var item_id: String = String(entry.get("item_id", ""))
	if slot.is_empty() or item_id.is_empty():
		return
	var kind: String = String(entry.get("kind", "player"))
	state.call("equip_gear", kind, slot, item_id)


func _as_dict(value: Variant) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return value as Dictionary
	return {}


func _as_array(value: Variant) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value as Array
	return []


func _emit(signal_name: String, args: Array) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus == null or not bus.has_signal(signal_name):
		return
	var call_args: Array = [signal_name]
	call_args.append_array(args)
	bus.callv("emit_signal", call_args)


func _notify(text: String) -> void:
	_emit("notification", [text])


func _play_cue(cue_id: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("play"):
		audio.call("play", cue_id)
