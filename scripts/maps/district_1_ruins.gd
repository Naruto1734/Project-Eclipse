extends MapBase

## District_1_Ruins: semi-open hub with enterable buildings, rooftop/alley loot,
## roaming Aberrants, upgrade station, skill/gear/pet kiosks and the Custom Store.

const ABERRANT_SCRIPT := preload("res://scripts/entities/aberrant.gd")
const LOOT_CONTAINER_SCRIPT := preload("res://scripts/entities/loot_container.gd")
const PICKUP_SCRIPT := preload("res://scripts/entities/pickup.gd")
const ZONE_GATE_SCRIPT := preload("res://scripts/entities/zone_gate.gd")
const WORKBENCH_SCRIPT := preload("res://scripts/entities/workbench.gd")
const MENU_KIOSK_SCRIPT := preload("res://scripts/entities/menu_kiosk.gd")

var roamers: Array[Node] = []
var district_notice_timer: float = 0.0

func setup(_spawn_tag: String) -> void:
	_build_map()
	setup_map("District_1_Ruins", Vector3(0.0, 1.0, 36.0), 0.0, "music_exploration")
	set_flag("district_reached", true)
	notify("District 1 Ruins — free roam. Visit the workbench, kiosks and arena gate.")

func _build_map() -> void:
	WorldBuilder.create_box(self, "DistrictGround", Vector3(80.0, 0.4, 110.0), Vector3(0.0, -0.2, 0.0), Color(0.15, 0.15, 0.16), true, "concrete")
	WorldBuilder.create_box(self, "MainRoad", Vector3(18.0, 0.06, 106.0), Vector3(0.0, 0.04, 0.0), Color(0.12, 0.13, 0.15), true, "wet_asphalt")
	WorldBuilder.create_box(self, "AlleyFloor", Vector3(9.0, 0.06, 52.0), Vector3(22.0, 0.04, 4.0), Color(0.17, 0.16, 0.15), true, "dirt_rubble")

	_build_building("BlockWest", Vector3(-17.0, 0.0, 16.0), Vector3(16.0, 9.0, 18.0), Color(0.22, 0.21, 0.20))
	_build_building("BlockEast", Vector3(17.0, 0.0, 8.0), Vector3(15.0, 11.0, 16.0), Color(0.20, 0.19, 0.19))
	_build_building("BlockNorthWest", Vector3(-17.0, 0.0, -22.0), Vector3(16.0, 12.0, 20.0), Color(0.19, 0.19, 0.21))
	_build_building("BlockNorthEast", Vector3(17.0, 0.0, -24.0), Vector3(15.0, 8.0, 18.0), Color(0.23, 0.21, 0.20))

	# Ramps to rooftop loot.
	WorldBuilder.create_ramp(self, "RoofRampWest", Vector3(5.0, 0.5, 17.0), Vector3(-17.0, 4.4, 30.0), 28.0, Color(0.21, 0.20, 0.19), "concrete")
	WorldBuilder.create_ramp(self, "RoofRampEast", Vector3(5.0, 0.5, 16.0), Vector3(17.0, 5.2, 22.0), 36.0, Color(0.21, 0.20, 0.19), "concrete")

	for i in range(12):
		var z := 40.0 - float(i) * 8.0
		var x := -6.0 if i % 2 == 0 else 6.0
		WorldBuilder.create_box(self, "StreetCover_%02d" % i, Vector3(2.8, 1.3, 1.4), Vector3(x, 0.7, z), Color(0.23, 0.22, 0.20), true, "concrete")
	WorldBuilder.create_debris(self, "DistrictDebris", Vector3(0.0, 0.1, 0.0), 60, 34.0, [Color(0.20, 0.19, 0.18), Color(0.14, 0.15, 0.16), Color(0.28, 0.25, 0.22)])

	var alley_crate: Node = LOOT_CONTAINER_SCRIPT.new()
	alley_crate.name = "AlleyKeyCrate"
	add_child(alley_crate)
	(alley_crate as Node3D).global_position = Vector3(22.0, 0.0, -3.0)
	alley_crate.call("configure", "crate", [
		{"item_id": "keycard_transit", "amount": 1},
		{"item_id": "bandage", "amount": 1},
	], "district_alley_key")

	var roof_cache: Node = LOOT_CONTAINER_SCRIPT.new()
	roof_cache.name = "RooftopCache"
	add_child(roof_cache)
	(roof_cache as Node3D).global_position = Vector3(-17.0, 9.2, 16.0)
	roof_cache.call("configure", "chest_metal", [
		{"item_id": "rift_shard", "amount": 2},
		{"item_id": "scrap", "amount": 4},
		{"item_id": "ammo_smg", "amount": 30},
	], "district_roof_cache")

	var interior_cache: Node = LOOT_CONTAINER_SCRIPT.new()
	interior_cache.name = "InteriorCache"
	add_child(interior_cache)
	(interior_cache as Node3D).global_position = Vector3(17.0, 0.0, 8.0)
	interior_cache.call("configure", "chest_wood", [
		{"item_id": "medkit", "amount": 1},
		{"item_id": "scrap", "amount": 3},
	], "district_interior_cache")

	var roof_pickup: Node = PICKUP_SCRIPT.new()
	roof_pickup.name = "RooftopBlueprint"
	add_child(roof_pickup)
	(roof_pickup as Node3D).global_position = Vector3(17.0, 11.2, 8.0)
	roof_pickup.call("configure", "blueprint_shotgun", 1, "district_blueprint_shotgun")

	var workbench: Node = WORKBENCH_SCRIPT.new()
	workbench.name = "Workbench"
	add_child(workbench)
	(workbench as Node3D).global_position = Vector3(0.0, 0.0, 9.0)

	_add_kiosk("SkillKiosk", 0, "Open Skill Points", Vector3(-4.5, 0.0, 14.0))
	_add_kiosk("PetGearKiosk", 2, "Open Pet Gear", Vector3(4.5, 0.0, 14.0))
	_add_kiosk("CustomStoreKiosk", 3, "Open Custom Store", Vector3(0.0, 0.0, 18.0))

	_spawn_roamer("DistrictPup_A", Vector3(-7.0, 0.6, 2.0))
	_spawn_roamer("DistrictPup_B", Vector3(7.0, 0.6, -12.0))
	_spawn_roamer("DistrictPup_C", Vector3(-6.0, 0.6, -28.0))
	_spawn_roamer("DistrictAberrant_D", Vector3(6.0, 0.6, 22.0))

	WorldBuilder.create_light(self, "DistrictMoon", Vector3(-20.0, 24.0, 18.0), Color(0.46, 0.54, 0.70), 1.4, 0.0)
	WorldBuilder.create_light(self, "RiftAccent", Vector3(5.0, 4.0, -30.0), Color(0.50, 0.18, 0.90), 2.2, 18.0)

	var back_gate: Node = ZONE_GATE_SCRIPT.new()
	back_gate.name = "GateToOutskirts"
	add_child(back_gate)
	(back_gate as Node3D).global_position = Vector3(0.0, 0.0, 50.0)
	back_gate.call("configure", "Ashfall_Outskirts", "from_district", "", "")

	var arena_gate: Node = ZONE_GATE_SCRIPT.new()
	arena_gate.name = "GateToArena"
	add_child(arena_gate)
	(arena_gate as Node3D).global_position = Vector3(0.0, 0.0, -50.0)
	arena_gate.call("configure", "Lab_Checkpoint_Arena", "from_district", "", "keycard_transit")

func _build_building(name: String, center: Vector3, size: Vector3, color: Color) -> void:
	var half_x := size.x * 0.5
	var half_z := size.z * 0.5
	var wall_t := 0.5
	WorldBuilder.create_box(self, name + "_Floor", Vector3(size.x, 0.4, size.z), center + Vector3(0.0, 0.1, 0.0), color * 0.8, true, "concrete")
	WorldBuilder.create_box(self, name + "_Roof", Vector3(size.x, 0.5, size.z), center + Vector3(0.0, size.y, 0.0), color * 0.75, true, "concrete")
	WorldBuilder.create_box(self, name + "_Back", Vector3(size.x, size.y, wall_t), center + Vector3(0.0, size.y * 0.5, -half_z), color, true, "concrete")
	WorldBuilder.create_box(self, name + "_Left", Vector3(wall_t, size.y, size.z), center + Vector3(-half_x, size.y * 0.5, 0.0), color, true, "concrete")
	WorldBuilder.create_box(self, name + "_Right", Vector3(wall_t, size.y, size.z), center + Vector3(half_x, size.y * 0.5, 0.0), color, true, "concrete")

	# Front wall split around a 3 m doorway.
	var door_w := 3.0
	var side_w := (size.x - door_w) * 0.5
	WorldBuilder.create_box(self, name + "_FrontL", Vector3(side_w, size.y, wall_t), center + Vector3(-(door_w * 0.5 + side_w * 0.5), size.y * 0.5, half_z), color, true, "concrete")
	WorldBuilder.create_box(self, name + "_FrontR", Vector3(side_w, size.y, wall_t), center + Vector3(door_w * 0.5 + side_w * 0.5, size.y * 0.5, half_z), color, true, "concrete")
	WorldBuilder.create_box(self, name + "_Lintel", Vector3(door_w, size.y - 3.0, wall_t), center + Vector3(0.0, 3.0 + (size.y - 3.0) * 0.5, half_z), color, true, "concrete")

func _add_kiosk(node_name: String, tab: int, label: String, pos: Vector3) -> void:
	var kiosk: Node = MENU_KIOSK_SCRIPT.new()
	kiosk.name = node_name
	add_child(kiosk)
	(kiosk as Node3D).global_position = pos
	kiosk.call("configure", tab, label, String(node_name).to_lower())

func _spawn_roamer(node_name: String, pos: Vector3) -> void:
	var roamer: Node = ABERRANT_SCRIPT.new()
	roamer.name = node_name
	add_child(roamer)
	(roamer as Node3D).global_position = pos
	roamer.call("setup", "aberrant", false)
	roamers.append(roamer)
