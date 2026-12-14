extends RefCounted
class_name ProductDatabase

## Custom, ad-free purchase catalog. Currency is earned in-game (credits).
## grants supports: items (Dictionary), currency (Dictionary), weapons (Array),
## flags (Array), gear (Dictionary with kind/slot/item_id), unlocks (Array).

const PRODUCTS: Dictionary = {
	"cosmetic_ashfall_skin": {
		"id": "cosmetic_ashfall_skin",
		"name": "Ashfall Skin",
		"category": "cosmetic",
		"price": 400,
		"currency": "credits",
		"description": "Cosmetic survivor outfit for Kaelen. No gameplay advantage.",
		"grants": {
			"items": {"cosmetic_ashfall_skin": 1},
			"currency": {},
			"weapons": [],
			"flags": ["cosmetic_ashfall_skin_unlocked"],
			"gear": {},
			"unlocks": [],
		},
		"flags": ["cosmetic_ashfall_skin_unlocked"],
	},
	"cosmetic_rift_warden_skin": {
		"id": "cosmetic_rift_warden_skin",
		"name": "Rift Warden Skin",
		"category": "cosmetic",
		"price": 900,
		"currency": "credits",
		"description": "Rare violet-black cosmetic outfit inspired by the rift wardens.",
		"grants": {
			"items": {"cosmetic_rift_warden_skin": 1},
			"currency": {},
			"weapons": [],
			"flags": ["cosmetic_rift_warden_skin_unlocked"],
			"gear": {},
			"unlocks": [],
		},
		"flags": ["cosmetic_rift_warden_skin_unlocked"],
	},
	"pet_bundle_survivor": {
		"id": "pet_bundle_survivor",
		"name": "Survivor Pet Bundle",
		"category": "bundle",
		"price": 650,
		"currency": "credits",
		"description": "Starter pet gear set plus spare neural collars for field taming.",
		"grants": {
			"items": {
				"pet_collar_basic": 1,
				"pet_claws_basic": 1,
				"pet_pack_basic": 1,
				"neural_collar": 6,
			},
			"currency": {},
			"weapons": [],
			"flags": ["pet_bundle_owned"],
			"gear": {"kind": "pet", "slot": "collar", "item_id": "pet_collar_basic"},
			"unlocks": [],
		},
		"flags": ["pet_bundle_owned"],
	},
	"starter_pack_resilience": {
		"id": "starter_pack_resilience",
		"name": "Resilience Starter Pack",
		"category": "bundle",
		"price": 300,
		"currency": "credits",
		"description": "Medical supplies, a kevlar vest and a small credit rebate.",
		"grants": {
			"items": {
				"medkit": 3,
				"bandage": 5,
				"energy_drink": 3,
				"vest_kevlar": 1,
			},
			"currency": {"credits": 50},
			"weapons": [],
			"flags": ["starter_pack_resilience_owned"],
			"gear": {"kind": "player", "slot": "vest", "item_id": "vest_kevlar"},
			"unlocks": [],
		},
		"flags": ["starter_pack_resilience_owned"],
	},
	"expansion_district_2": {
		"id": "expansion_district_2",
		"name": "District 2 Expansion",
		"category": "expansion",
		"price": 1200,
		"currency": "credits",
		"description": "Unlocks the District 2 district progression flag and its supply cache.",
		"grants": {
			"items": {"scrap": 40, "ammo_ar": 60},
			"currency": {},
			"weapons": [],
			"flags": ["district_2_unlocked", "expansion_district_2"],
			"gear": {},
			"unlocks": ["district_2"],
		},
		"flags": ["district_2_unlocked", "expansion_district_2"],
	},
	"expansion_apex_raid": {
		"id": "expansion_apex_raid",
		"name": "Apex Raid Expansion",
		"category": "expansion",
		"price": 2000,
		"currency": "credits",
		"description": "Unlocks the Apex Raid progression flag and a rare rift shard cache.",
		"grants": {
			"items": {"rift_shard": 10, "ammo_sniper": 60},
			"currency": {},
			"weapons": [],
			"flags": ["apex_raid_unlocked", "expansion_apex_raid"],
			"gear": {},
			"unlocks": ["apex_raid"],
		},
		"flags": ["apex_raid_unlocked", "expansion_apex_raid"],
	},
}


static func get_product(id: String) -> Dictionary:
	var entry: Variant = PRODUCTS.get(id, null)
	if typeof(entry) == TYPE_DICTIONARY:
		return (entry as Dictionary).duplicate(true)
	return {}


static func all_products() -> Dictionary:
	return PRODUCTS.duplicate(true)
