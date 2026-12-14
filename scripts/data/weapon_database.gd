extends RefCounted
class_name WeaponDatabase

## Static weapon catalog. fire_rate is measured in shots per second.
## order maps 0-5 onto weapon_1..weapon_5 / cycle selection.

const WEAPONS: Dictionary = {
	"pistol": {
		"id": "pistol",
		"name": "Pistol",
		"magazine": 12,
		"reserve": 72,
		"damage": 24.0,
		"fire_rate": 4.5,
		"reload_time": 1.3,
		"spread": 0.02,
		"range": 60.0,
		"ammo_item": "ammo_pistol",
		"pellets": 1,
		"sound": "gun_pistol_fire",
		"type": "pistol",
		"order": 0,
	},
	"smg": {
		"id": "smg",
		"name": "Submachine Gun",
		"magazine": 30,
		"reserve": 180,
		"damage": 15.0,
		"fire_rate": 10.0,
		"reload_time": 1.7,
		"spread": 0.045,
		"range": 45.0,
		"ammo_item": "ammo_smg",
		"pellets": 1,
		"sound": "gun_smg_fire",
		"type": "smg",
		"order": 1,
	},
	"shotgun": {
		"id": "shotgun",
		"name": "Shotgun",
		"magazine": 6,
		"reserve": 36,
		"damage": 12.0,
		"fire_rate": 1.2,
		"reload_time": 2.4,
		"spread": 0.09,
		"range": 28.0,
		"ammo_item": "ammo_shotgun",
		"pellets": 8,
		"sound": "gun_shotgun_fire",
		"type": "shotgun",
		"order": 2,
	},
	"ar": {
		"id": "ar",
		"name": "Assault Rifle",
		"magazine": 30,
		"reserve": 150,
		"damage": 28.0,
		"fire_rate": 7.0,
		"reload_time": 2.0,
		"spread": 0.03,
		"range": 90.0,
		"ammo_item": "ammo_ar",
		"pellets": 1,
		"sound": "gun_ar_fire",
		"type": "ar",
		"order": 3,
	},
	"sniper": {
		"id": "sniper",
		"name": "Sniper Rifle",
		"magazine": 5,
		"reserve": 25,
		"damage": 110.0,
		"fire_rate": 0.8,
		"reload_time": 2.6,
		"spread": 0.005,
		"range": 180.0,
		"ammo_item": "ammo_sniper",
		"pellets": 1,
		"sound": "gun_sniper_fire",
		"type": "sniper",
		"order": 4,
	},
	"neural_tamer": {
		"id": "neural_tamer",
		"name": "Neural Tamer",
		"magazine": 1,
		"reserve": 12,
		"damage": 6.0,
		"fire_rate": 1.5,
		"reload_time": 1.8,
		"spread": 0.01,
		"range": 22.0,
		"ammo_item": "neural_collar",
		"pellets": 1,
		"sound": "tamer_dart",
		"type": "tamer",
		"order": 5,
	},
}


static func get_weapon(id: String) -> Dictionary:
	var entry: Variant = WEAPONS.get(id, null)
	if typeof(entry) == TYPE_DICTIONARY:
		return (entry as Dictionary).duplicate(true)
	return {}


static func all_weapons() -> Dictionary:
	return WEAPONS.duplicate(true)


static func order(id: String) -> int:
	var weapon: Dictionary = get_weapon(id)
	if weapon.is_empty():
		return -1
	return int(weapon.get("order", -1))
