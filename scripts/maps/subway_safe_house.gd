extends MapBase

## Subway_SafeHouse: safe prologue/hub. Zero enemies.
## Teaches movement, door opening and locker looting, then leads upstairs.

const LOOT_CONTAINER_SCRIPT := preload("res://scripts/entities/loot_container.gd")
const DOOR_SCRIPT := preload("res://scripts/entities/door.gd")
const ZONE_GATE_SCRIPT := preload("res://scripts/entities/zone_gate.gd")

var intro_active: bool = false
var intro_stage: int = 0
var spawn_origin: Vector3 = Vector3.ZERO
var locker_looted: bool = false
var blast_door: Node
var intro_timers: Array[Timer] = []

func setup(spawn_tag: String) -> void:
	_build_map()
	setup_map("Subway_SafeHouse", Vector3(0.0, 1.0, 27.0), 0.0, "music_safehouse")
	spawn_origin = Vector3(0.0, 1.0, 27.0)

	if spawn_tag == "intro" and not GameState.get_flag("intro_complete"):
		intro_active = true
		_start_intro_sequence()
	else:
		notify("Subway Safehouse — no hostiles detected.")

func _build_map() -> void:
	WorldBuilder.create_room(
		self,
		"TransitTunnel",
		Vector3(14.0, 6.0, 80.0),
		Vector3(0.0, 3.0, -6.0),
		Color(0.17, 0.18, 0.20),
		"concrete"
	)

	# Rails, sleepers and wet patches give early surface-aware footsteps.
	WorldBuilder.create_box(self, "RailLeft", Vector3(0.16, 0.16, 78.0), Vector3(-1.25, 0.08, -6.0), Color(0.35, 0.36, 0.38), true, "metal_grate")
	WorldBuilder.create_box(self, "RailRight", Vector3(0.16, 0.16, 78.0), Vector3(1.25, 0.08, -6.0), Color(0.35, 0.36, 0.38), true, "metal_grate")
	for i in range(36):
		var z := 26.0 - float(i) * 1.9
		WorldBuilder.create_box(self, "Sleeper_%02d" % i, Vector3(3.2, 0.10, 0.28), Vector3(0.0, 0.06, z), Color(0.12, 0.10, 0.09), true, "wood_floor")
	for i in range(8):
		var z := 22.0 - float(i) * 8.0
		WorldBuilder.create_box(self, "WetPatch_%02d" % i, Vector3(5.0, 0.02, 1.4), Vector3(2.9, 0.015, z), Color(0.08, 0.12, 0.16), false, "water_puddle")

	# Utility trench and overhead conduit.
	WorldBuilder.create_box(self, "TrenchGrate", Vector3(1.6, 0.05, 70.0), Vector3(5.7, 0.06, -6.0), Color(0.22, 0.23, 0.25), true, "metal_grate")
	WorldBuilder.create_box(self, "ConduitLeft", Vector3(0.18, 0.18, 76.0), Vector3(-5.9, 4.8, -6.0), Color(0.30, 0.26, 0.18), false, "metal_grate")
	WorldBuilder.create_box(self, "ConduitRight", Vector3(0.18, 0.18, 76.0), Vector3(5.9, 4.6, -6.0), Color(0.30, 0.26, 0.18), false, "metal_grate")

	# Starter locker.
	var locker: Node = LOOT_CONTAINER_SCRIPT.new()
	locker.name = "StarterLocker"
	add_child(locker)
	(locker as Node3D).global_position = Vector3(-5.5, 0.0, 13.0)
	var loot: Array[Dictionary] = [
		{"item_id": "bandage", "amount": 1},
		{"item_id": "energy_drink", "amount": 1},
		{"item_id": "ammo_pistol", "amount": 12},
	]
	locker.call("configure", "locker", loot, "subway_starter_locker")

	# Leaking serum canister and violet rift residue.
	WorldBuilder.create_cylinder(self, "SerumCanister", 0.35, 1.2, Vector3(5.6, 0.6, 5.0), Color(0.34, 0.08, 0.55), true, "metal_grate")
	var glow := WorldBuilder.create_light(self, "SerumGlow", Vector3(5.2, 1.4, 5.0), Color(0.55, 0.20, 1.0), 2.0, 8.0)
	glow.set_meta("serum", true)

	# Blast door seals the transit exit.
	blast_door = DOOR_SCRIPT.new()
	blast_door.name = "BlastDoor"
	add_child(blast_door)
	(blast_door as Node3D).global_position = Vector3(0.0, 0.0, 1.0)
	blast_door.call("configure", Vector3(6.4, 4.2, 0.7), Color(0.24, 0.25, 0.27), "")

	# Stairs and upper landing.
	WorldBuilder.create_ramp(self, "StairLower", Vector3(8.0, 0.5, 12.0), Vector3(0.0, 1.2, -12.0), 14.0, Color(0.20, 0.20, 0.22), "concrete")
	WorldBuilder.create_ramp(self, "StairUpper", Vector3(8.0, 0.5, 11.0), Vector3(0.0, 2.5, -21.0), 14.0, Color(0.20, 0.20, 0.22), "concrete")
	WorldBuilder.create_box(self, "UpperLanding", Vector3(10.0, 0.4, 12.0), Vector3(0.0, 2.9, -28.0), Color(0.18, 0.18, 0.20), true, "concrete")

	var gate: Node = ZONE_GATE_SCRIPT.new()
	gate.name = "GateToOutskirts"
	add_child(gate)
	(gate as Node3D).global_position = Vector3(0.0, 3.1, -32.0)
	gate.call("configure", "Ashfall_Outskirts", "from_safehouse", "", "")

func _start_intro_sequence() -> void:
	_queue_intro_step(1.2, "Violet-black fog. Screams behind the blast door.", "voice_opening")
	_queue_intro_step(4.2, "Kaelen... wake up. Move with WASD or the left stick.", "voice_kaelen_wake")
	_queue_intro_step(8.0, "The leaking serum is resonating. Your body should not be this calm.", "voice_serum")
	_queue_intro_step(12.0, "Search the rusted locker. Interact with E or the context button.", "")

func _queue_intro_step(delay: float, text: String, voice_cue: String) -> void:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = delay
	add_child(timer)
	intro_timers.append(timer)
	timer.timeout.connect(func() -> void:
		notify(text)
		if not voice_cue.is_empty():
			AudioManager.play_voice(voice_cue)
	)

func _process(_delta: float) -> void:
	if intro_active and intro_stage == 0 and player != null:
		if player.global_position.distance_to(spawn_origin) > 3.0:
			intro_stage = 1
			notify("Good. Sprint with Shift or push the stick past the outer ring.")

	if not locker_looted:
		if _locker_was_looted():
			locker_looted = true
			set_flag("subway_locker_looted", true)
			notify("Starter gear secured. The blast door pressure has dropped.")
			if blast_door != null and blast_door.has_method("open"):
				blast_door.call("open", true)
			if intro_active:
				intro_stage = 2
				_end_intro()

	if intro_active and intro_stage >= 1 and locker_looted:
		_end_intro()

func _locker_was_looted() -> bool:
	if GameState.get_flag("looted_subway_starter_locker"):
		return true
	if GameState.inventory.get("energy_drink", 0) >= 2:
		return true
	if GameState.inventory.get("bandage", 0) >= 3:
		return true
	if GameState.inventory.get("ammo_pistol", 0) >= 24:
		return true
	return false

func _end_intro() -> void:
	intro_active = false
	set_flag("intro_complete", true)
	notify("Progression unlocked: Ashfall Outskirts.")
