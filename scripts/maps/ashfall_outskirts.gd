extends MapBase

## Ashfall_Outskirts: ruined street with cover, loot and the first taming encounter.
## Two Ash-Pups are aggressive; one weakened Ash-Pup accepts a Neural Collar (T).

const ABERRANT_SCRIPT := preload("res://scripts/entities/aberrant.gd")
const LOOT_CONTAINER_SCRIPT := preload("res://scripts/entities/loot_container.gd")
const PICKUP_SCRIPT := preload("res://scripts/entities/pickup.gd")
const ZONE_GATE_SCRIPT := preload("res://scripts/entities/zone_gate.gd")

var aggressive_pups: Array[Node] = []
var tameable_pup: Node
var cleared: bool = false
var check_timer: float = 0.0
var first_combat_notice: bool = false

func setup(spawn_tag: String) -> void:
	_build_map()
	setup_map("Ashfall_Outskirts", Vector3(0.0, 1.0, 34.0), 0.0, "music_exploration")

	if not EventBus.pet_tamed.is_connected(_on_pet_tamed):
		EventBus.pet_tamed.connect(_on_pet_tamed)

	if GameState.get_flag("ashfall_cleared"):
		cleared = true
		notify("Ashfall Outskirts — route to District 1 is open.")
	else:
		notify("Ashfall Outskirts — two Ash-Pups are hunting you. One is weakened.")

func _build_map() -> void:
	WorldBuilder.create_box(self, "Street", Vector3(46.0, 0.4, 120.0), Vector3(0.0, -0.2, 0.0), Color(0.14, 0.15, 0.17), true, "wet_asphalt")
	WorldBuilder.create_box(self, "LeftSidewalk", Vector3(7.0, 0.5, 120.0), Vector3(-18.0, 0.05, 0.0), Color(0.22, 0.22, 0.23), true, "concrete")
	WorldBuilder.create_box(self, "RightSidewalk", Vector3(7.0, 0.5, 120.0), Vector3(18.0, 0.05, 0.0), Color(0.22, 0.22, 0.23), true, "concrete")

	for i in range(10):
		var z := 42.0 - float(i) * 9.0
		var side := -1.0 if i % 2 == 0 else 1.0
		WorldBuilder.create_box(self, "RuinFacade_%02d" % i, Vector3(12.0, 9.0 + float(i % 3) * 2.0, 8.0), Vector3(side * 23.0, 4.5, z), Color(0.20, 0.19, 0.18), true, "concrete")
		WorldBuilder.create_box(self, "WindowVoid_%02d" % i, Vector3(0.2, 2.0, 3.0), Vector3(side * 16.9, 5.0, z), Color(0.05, 0.06, 0.08), false, "concrete")

	# Cover that produces concrete, metal and rubble footsteps.
	var cover_spots: Array[Vector3] = [
		Vector3(-6.0, 0.6, 22.0),
		Vector3(5.5, 0.7, 12.0),
		Vector3(-3.0, 0.6, 2.0),
		Vector3(8.0, 0.8, -10.0),
		Vector3(-8.5, 0.7, -22.0),
	]
	for i in range(cover_spots.size()):
		var surface := "metal_grate" if i % 2 == 0 else "dirt_rubble"
		WorldBuilder.create_box(self, "Cover_%02d" % i, Vector3(3.2, 1.4, 1.6), cover_spots[i], Color(0.25, 0.24, 0.22), true, surface)

	for i in range(7):
		var z := 18.0 - float(i) * 9.0
		WorldBuilder.create_box(self, "Puddle_%02d" % i, Vector3(4.0, 0.02, 2.4), Vector3(float(i % 3 - 1) * 5.0, 0.02, z), Color(0.07, 0.10, 0.14), false, "water_puddle")

	WorldBuilder.create_debris(self, "StreetDebris", Vector3(0.0, 0.1, -4.0), 34, 19.0, [Color(0.22, 0.20, 0.18), Color(0.16, 0.16, 0.17), Color(0.30, 0.27, 0.24)])

	# Loot crates.
	var crate_data: Array[Dictionary] = [
		{"pos": Vector3(-14.0, 0.0, 20.0), "loot": [{"item_id": "ammo_pistol", "amount": 18}, {"item_id": "bandage", "amount": 1}], "id": "outskirts_crate_a"},
		{"pos": Vector3(13.5, 0.0, -4.0), "loot": [{"item_id": "medkit", "amount": 1}, {"item_id": "scrap", "amount": 2}], "id": "outskirts_crate_b"},
		{"pos": Vector3(-12.0, 0.0, -28.0), "loot": [{"item_id": "energy_drink", "amount": 1}, {"item_id": "ammo_pistol", "amount": 12}], "id": "outskirts_crate_c"},
	]
	for data in crate_data:
		var crate: Node = LOOT_CONTAINER_SCRIPT.new()
		crate.name = data["id"]
		add_child(crate)
		(crate as Node3D).global_position = data["pos"]
		crate.call("configure", "crate", data["loot"], data["id"])

	# Neural Collar pickup near the weakened pup.
	var collar: Node = PICKUP_SCRIPT.new()
	collar.name = "NeuralCollarPickup"
	add_child(collar)
	(collar as Node3D).global_position = Vector3(6.5, 0.7, -18.0)
	collar.call("configure", "neural_collar", 1, "outskirts_neural_collar")

	# Hostiles.
	var pup_a: Node = ABERRANT_SCRIPT.new()
	pup_a.name = "AshPup_A"
	add_child(pup_a)
	(pup_a as Node3D).global_position = Vector3(-4.0, 0.6, 8.0)
	pup_a.call("setup", "ash_pup", false)
	aggressive_pups.append(pup_a)

	var pup_b: Node = ABERRANT_SCRIPT.new()
	pup_b.name = "AshPup_B"
	add_child(pup_b)
	(pup_b as Node3D).global_position = Vector3(5.0, 0.6, -6.0)
	pup_b.call("setup", "ash_pup", false)
	aggressive_pups.append(pup_b)

	tameable_pup = ABERRANT_SCRIPT.new()
	tameable_pup.name = "AshPup_Weakened"
	add_child(tameable_pup)
	(tameable_pup as Node3D).global_position = Vector3(8.5, 0.6, -22.0)
	tameable_pup.call("setup", "ash_pup", true)

	WorldBuilder.create_light(self, "StreetMoon", Vector3(12.0, 18.0, 10.0), Color(0.52, 0.60, 0.82), 1.6, 0.0)

	var gate: Node = ZONE_GATE_SCRIPT.new()
	gate.name = "GateToDistrict"
	add_child(gate)
	(gate as Node3D).global_position = Vector3(0.0, 0.0, -52.0)
	gate.call("configure", "District_1_Ruins", "from_outskirts", "ashfall_cleared", "")

func _process(delta: float) -> void:
	if cleared:
		return

	check_timer += delta
	if check_timer < 0.5:
		return
	check_timer = 0.0

	var any_aggressive_alive := false
	for pup in aggressive_pups:
		if is_instance_valid(pup):
			any_aggressive_alive = true
			break

	if not any_aggressive_alive and is_instance_valid(tameable_pup):
		if tameable_pup.has_method("is_tamed") and not tameable_pup.call("is_tamed"):
			# Killing the third pup still clears the street; taming is the better route.
			pass
	_clear_zone("Aggressive Ash-Pups neutralized.")

func _on_pet_tamed(_pet_id: String) -> void:
	_clear_zone("Neural link established. The street is clear.")

func _clear_zone(reason: String) -> void:
	if cleared:
		return
	cleared = true
	set_flag("ashfall_cleared", true)
	GameState.add_item("rift_shard", 1)
	notify("%s Route to District 1 unlocked." % reason)
	EventBus.save_requested.emit()
