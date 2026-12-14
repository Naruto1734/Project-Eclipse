extends RefCounted
class_name BossDatabase

## Static Apex Boss catalog. Form order is the activation order.
## phase_threshold is the fraction of that form's HP at which the next form begins
## (0.0 means the form must be reduced to zero HP before transitioning).

const BOSSES: Dictionary = {
	"vorgath_flayed_hound": {
		"id": "vorgath_flayed_hound",
		"name": "Vorgath, The Flayed Hound",
		"forms": [
			{
				"name": "Vorgath, The Flayed Hound",
				"health": 900.0,
				"damage": 34.0,
				"speed": 7.4,
				"telegraph_cue": "boss_charge_windup",
				"attack_cue": "boss_roar",
				"transition_cue": "",
				"phase_threshold": 0.0,
			},
		],
		"loot": [
			{"item_id": "rift_shard", "amount": 3},
			{"item_id": "blueprint_shotgun", "amount": 1},
		],
	},
	"director_aris_thorne": {
		"id": "director_aris_thorne",
		"name": "Director Aris Thorne",
		"forms": [
			{
				"name": "Director Aris Thorne",
				"health": 700.0,
				"damage": 26.0,
				"speed": 4.6,
				"telegraph_cue": "boss_charge_windup",
				"attack_cue": "boss_roar",
				"transition_cue": "boss_form2_mutate",
				"phase_threshold": 0.0,
			},
			{
				"name": "The Husk",
				"health": 1100.0,
				"damage": 38.0,
				"speed": 5.2,
				"telegraph_cue": "boss_ground_shake",
				"attack_cue": "boss_roar",
				"transition_cue": "boss_form3_awaken",
				"phase_threshold": 0.5,
			},
			{
				"name": "Sovereign of Ash",
				"health": 1600.0,
				"damage": 52.0,
				"speed": 5.8,
				"telegraph_cue": "boss_ground_shake",
				"attack_cue": "boss_roar",
				"transition_cue": "",
				"phase_threshold": 0.0,
			},
		],
		"loot": [
			{"item_id": "blueprint_ar", "amount": 1},
			{"item_id": "rift_shard", "amount": 5},
			{"item_id": "keycard_transit", "amount": 1},
		],
	},
}


static func get_boss(id: String) -> Dictionary:
	var entry: Variant = BOSSES.get(id, null)
	if typeof(entry) == TYPE_DICTIONARY:
		return (entry as Dictionary).duplicate(true)
	return {}


static func get_forms(id: String) -> Array:
	var boss: Dictionary = get_boss(id)
	if boss.is_empty():
		return []
	var forms: Variant = boss.get("forms", null)
	if typeof(forms) == TYPE_ARRAY:
		return (forms as Array).duplicate(true)
	return []


static func all_bosses() -> Dictionary:
	return BOSSES.duplicate(true)
