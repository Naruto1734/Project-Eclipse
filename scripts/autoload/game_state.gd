extends Node

const STARTING_SKILLS: Dictionary = {
	"vitality": 0,
	"endurance": 0,
	"focus": 0,
	"handling": 0,
	"taming": 0,
}

const BASE_STATS: Dictionary = {
	"max_health": 100.0,
	"move_speed": 5.2,
	"sprint_speed": 7.8,
	"max_stamina": 100.0,
	"stamina_regen": 18.0,
	"damage_multiplier": 1.0,
	"armor": 0.0,
	"reload_speed": 1.0,
	"tame_power": 1.0,
}

var current_zone: String = ""
var player_level: int = 1
var xp: int = 0
var skill_points: int = 1
var skills: Dictionary = STARTING_SKILLS.duplicate(true)
var inventory: Dictionary = {}
var currency: Dictionary = {"credits": 250, "tokens": 0}
var owned_weapons: Array = ["pistol"]
var equipped_weapon: String = "pistol"
var weapon_upgrades: Dictionary = {}
var attachments: Dictionary = {}
var player_gear: Dictionary = {"vest": "", "helmet": "", "boots": ""}
var pet_gear: Dictionary = {"collar": "", "claws": "", "pack": ""}
var pet: Dictionary = {"owned": false, "id": "", "name": "", "level": 1, "xp": 0, "command": "Follow"}
var progression: Dictionary = {
	"intro_complete": false,
	"outskirts_unlocked": false,
	"district_unlocked": false,
	"arena_unlocked": false,
	"boss_defeated": false,
	"tamed_first_pet": false,
}

func _ready() -> void:
	reset_to_defaults()

func reset_to_defaults() -> void:
	current_zone = "Subway_SafeHouse"
	player_level = 1
	xp = 0
	skill_points = 1
	skills = STARTING_SKILLS.duplicate(true)
	inventory = {}
	currency = {"credits": 250, "tokens": 0}
	owned_weapons = ["pistol"]
	equipped_weapon = "pistol"
	weapon_upgrades = {}
	attachments = {}
	player_gear = {"vest": "", "helmet": "", "boots": ""}
	pet_gear = {"collar": "", "claws": "", "pack": ""}
	pet = {"owned": false, "id": "", "name": "", "level": 1, "xp": 0, "command": "Follow"}
	progression = {
		"intro_complete": false,
		"outskirts_unlocked": false,
		"district_unlocked": false,
		"arena_unlocked": false,
		"boss_defeated": false,
		"tamed_first_pet": false,
	}
	add_item("pistol", 1)
	add_item("bandage", 2)
	add_item("medkit", 1)
	add_item("energy_drink", 1)
	add_item("ammo_pistol", 12)

func add_item(item_id: String, amount: int = 1) -> bool:
	if item_id == "" or amount == 0:
		return false
	var current_amount: int = int(inventory.get(item_id, 0))
	inventory[item_id] = maxi(0, current_amount + amount)
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	EventBus.inventory_changed.emit()
	if amount > 0:
		EventBus.item_picked_up.emit(item_id, amount)
	return true

func has_item(item_id: String, amount: int = 1) -> bool:
	return int(inventory.get(item_id, 0)) >= amount

func remove_item(item_id: String, amount: int = 1) -> bool:
	if not has_item(item_id, amount):
		return false
	inventory[item_id] = int(inventory.get(item_id, 0)) - amount
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	EventBus.inventory_changed.emit()
	return true

func consume_item(item_id: String) -> bool:
	if not remove_item(item_id, 1):
		return false
	EventBus.consumable_changed.emit(item_id, 0.0)
	return true

func add_currency(kind: String, amount: int) -> void:
	if kind == "":
		return
	currency[kind] = int(currency.get(kind, 0)) + amount
	EventBus.currency_changed.emit(kind, int(currency[kind]))

func spend_currency(kind: String, amount: int) -> bool:
	if amount < 0:
		return false
	var current_amount: int = int(currency.get(kind, 0))
	if current_amount < amount:
		return false
	currency[kind] = current_amount - amount
	EventBus.currency_changed.emit(kind, int(currency[kind]))
	return true

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var leveled: bool = false
	while xp >= _xp_threshold_for_level(player_level):
		xp -= _xp_threshold_for_level(player_level)
		player_level += 1
		skill_points += 1
		leveled = true
		EventBus.player_leveled.emit(player_level)
	if leveled:
		EventBus.skill_points_changed.emit(skill_points)

func allocate_skill(skill_id: String) -> bool:
	if not skills.has(skill_id):
		return false
	if skill_points <= 0:
		return false
	skills[skill_id] = int(skills.get(skill_id, 0)) + 1
	skill_points -= 1
	EventBus.skill_points_changed.emit(skill_points)
	return true

func get_stat(stat_id: String) -> float:
	var value: float = float(BASE_STATS.get(stat_id, 0.0))
	value += _skill_bonus(stat_id)
	value += _gear_bonus(player_gear, stat_id)
	if bool(pet.get("owned", false)):
		value += _gear_bonus(pet_gear, stat_id) * 0.25
	return value

func is_weapon_owned(weapon_id: String) -> bool:
	return owned_weapons.has(weapon_id)

func unlock_weapon(weapon_id: String) -> void:
	if weapon_id == "":
		return
	if not owned_weapons.has(weapon_id):
		owned_weapons.append(weapon_id)
		EventBus.inventory_changed.emit()

func equip_weapon(weapon_id: String) -> bool:
	if not is_weapon_owned(weapon_id):
		return false
	equipped_weapon = weapon_id
	EventBus.weapon_changed.emit(weapon_id)
	return true

func equip_gear(kind: String, slot: String, item_id: String) -> bool:
	var target: Dictionary = player_gear
	if kind == "pet":
		target = pet_gear
	elif kind != "player":
		return false
	if not target.has(slot):
		return false
	if item_id != "" and not has_item(item_id, 1):
		return false
	target[slot] = item_id
	if kind == "player":
		player_gear = target
	else:
		pet_gear = target
	EventBus.inventory_changed.emit()
	return true

func set_flag(flag: String, value: bool = true) -> void:
	if flag == "":
		return
	progression[flag] = value
	if flag == "quest_stage":
		EventBus.quest_stage_changed.emit(str(value))

func get_flag(flag: String, default_value: bool = false) -> bool:
	return bool(progression.get(flag, default_value))

func to_dict() -> Dictionary:
	return {
		"current_zone": current_zone,
		"player_level": player_level,
		"xp": xp,
		"skill_points": skill_points,
		"skills": skills.duplicate(true),
		"inventory": inventory.duplicate(true),
		"currency": currency.duplicate(true),
		"owned_weapons": owned_weapons.duplicate(),
		"equipped_weapon": equipped_weapon,
		"weapon_upgrades": weapon_upgrades.duplicate(true),
		"attachments": attachments.duplicate(true),
		"player_gear": player_gear.duplicate(true),
		"pet_gear": pet_gear.duplicate(true),
		"pet": pet.duplicate(true),
		"progression": progression.duplicate(true),
	}

func from_dict(data: Dictionary) -> void:
	reset_to_defaults()
	if data.is_empty():
		return
	current_zone = str(data.get("current_zone", current_zone))
	player_level = maxi(1, int(data.get("player_level", player_level)))
	xp = maxi(0, int(data.get("xp", xp)))
	skill_points = maxi(0, int(data.get("skill_points", skill_points)))

	var loaded_skills: Dictionary = data.get("skills", {}) as Dictionary
	for key in STARTING_SKILLS.keys():
		skills[key] = int(loaded_skills.get(key, STARTING_SKILLS[key]))

	inventory = _sanitize_int_dict(data.get("inventory", inventory) as Dictionary)
	currency = _sanitize_int_dict(data.get("currency", currency) as Dictionary)
	if not currency.has("credits"):
		currency["credits"] = 250
	if not currency.has("tokens"):
		currency["tokens"] = 0

	owned_weapons.clear()
	var loaded_weapons: Array = data.get("owned_weapons", ["pistol"]) as Array
	for weapon_id in loaded_weapons:
		var weapon_name: String = str(weapon_id)
		if weapon_name != "" and not owned_weapons.has(weapon_name):
			owned_weapons.append(weapon_name)
	if owned_weapons.is_empty():
		owned_weapons.append("pistol")

	equipped_weapon = str(data.get("equipped_weapon", equipped_weapon))
	if not owned_weapons.has(equipped_weapon):
		equipped_weapon = str(owned_weapons[0])

	weapon_upgrades = (data.get("weapon_upgrades", {}) as Dictionary).duplicate(true)
	attachments = (data.get("attachments", {}) as Dictionary).duplicate(true)

	var loaded_player_gear: Dictionary = data.get("player_gear", {}) as Dictionary
	for slot in player_gear.keys():
		player_gear[slot] = str(loaded_player_gear.get(slot, ""))
	var loaded_pet_gear: Dictionary = data.get("pet_gear", {}) as Dictionary
	for slot in pet_gear.keys():
		pet_gear[slot] = str(loaded_pet_gear.get(slot, ""))

	var loaded_pet: Dictionary = data.get("pet", {}) as Dictionary
	pet["owned"] = bool(loaded_pet.get("owned", pet.get("owned", false)))
	pet["id"] = str(loaded_pet.get("id", pet.get("id", "")))
	pet["name"] = str(loaded_pet.get("name", pet.get("name", "")))
	pet["level"] = maxi(1, int(loaded_pet.get("level", pet.get("level", 1))))
	pet["xp"] = maxi(0, int(loaded_pet.get("xp", pet.get("xp", 0))))
	pet["command"] = str(loaded_pet.get("command", pet.get("command", "Follow")))

	var loaded_progression: Dictionary = data.get("progression", {}) as Dictionary
	for key in progression.keys():
		progression[key] = bool(loaded_progression.get(key, progression[key]))

	# Ensure starting consumables/weapons exist minimally after load if inventory empty.
	if not owned_weapons.has("pistol"):
		owned_weapons.append("pistol")

func _xp_threshold_for_level(level: int) -> int:
	return 100 + level * 50

func _skill_bonus(stat_id: String) -> float:
	var vitality_rank: int = int(skills.get("vitality", 0))
	var endurance_rank: int = int(skills.get("endurance", 0))
	var focus_rank: int = int(skills.get("focus", 0))
	var handling_rank: int = int(skills.get("handling", 0))
	var taming_rank: int = int(skills.get("taming", 0))
	match stat_id:
		"max_health":
			return float(vitality_rank) * 10.0
		"armor":
			return float(vitality_rank) * 0.5
		"move_speed":
			return float(endurance_rank) * 0.12
		"sprint_speed":
			return float(endurance_rank) * 0.2
		"max_stamina":
			return float(endurance_rank) * 6.0
		"stamina_regen":
			return float(endurance_rank) * 0.8
		"damage_multiplier":
			return float(focus_rank) * 0.04
		"reload_speed":
			return float(handling_rank) * 0.03
		"tame_power":
			return float(taming_rank) * 0.35
		_:
			return 0.0

func _gear_bonus(gear: Dictionary, stat_id: String) -> float:
	var total: float = 0.0
	for slot in gear.keys():
		var item_id: String = str(gear.get(slot, ""))
		if item_id == "":
			continue
		var item: Dictionary = _get_item_data(item_id)
		if item.is_empty():
			continue
		var stats: Dictionary = item.get("stats", {}) as Dictionary
		if stats.has(stat_id):
			total += float(stats.get(stat_id, 0.0))
		if stat_id == "armor" and item.has("armor"):
			total += float(item.get("armor", 0.0))
		if stat_id == "max_health" and item.has("health_bonus"):
			total += float(item.get("health_bonus", 0.0))
	return total

func _get_item_data(item_id: String) -> Dictionary:
	if item_id == "":
		return {}
	var script_path: String = "res://scripts/data/item_database.gd"
	if not ResourceLoader.exists(script_path):
		return {}
	var script_res: Resource = load(script_path)
	if script_res == null:
		return {}
	# ItemDatabase.get_item is expected to be static.
	if script_res is Script:
		var methods: Array = (script_res as Script).get_script_method_list()
		var has_get_item: bool = false
		for m in methods:
			if m is Dictionary and str((m as Dictionary).get("name", "")) == "get_item":
				has_get_item = true
				break
		if has_get_item:
			var result: Variant = (script_res as Script).call("get_item", item_id)
			if typeof(result) == TYPE_DICTIONARY:
				return result as Dictionary
		# Fallback: attempt direct call (covers static methods in some Godot builds).
		var fallback: Variant = script_res.call("get_item", item_id)
		if typeof(fallback) == TYPE_DICTIONARY:
			return fallback as Dictionary
	return {}

func _sanitize_int_dict(source: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in source.keys():
		var name: String = str(key)
		if name == "":
			continue
		result[name] = int(source.get(key, 0))
	return result
