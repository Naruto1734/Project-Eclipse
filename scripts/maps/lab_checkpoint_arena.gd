extends MapBase

## Lab_Checkpoint_Arena: sealed boss arena.
## First visit: Vorgath (one form). After Vorgath falls: Director Aris Thorne,
## The Husk, and Sovereign of Ash through BossPhaseController.

const BOSS_SCRIPT := preload("res://scripts/entities/boss.gd")
const ZONE_GATE_SCRIPT := preload("res://scripts/entities/zone_gate.gd")

var current_boss_id: String = "vorgath_flayed_hound"
var boss_node: Node
var victory_timer: float = 0.0
var victory_pending: bool = false

func setup(_spawn_tag: String) -> void:
	_build_map()
	setup_map("Lab_Checkpoint_Arena", Vector3(0.0, 1.0, -34.0), 180.0, "music_boss")

	if GameState.get_flag("vorgath_defeated"):
		current_boss_id = "director_aris_thorne"

	if not EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.connect(_on_boss_defeated)

	_spawn_boss(current_boss_id)

	if GameState.get_flag("arena_cleared"):
		notify("Lab Checkpoint — arena gate open. Boss signature dormant.")
	else:
		notify("Lab Checkpoint — arena gates sealed. Boss signature detected.")

func _build_map() -> void:
	WorldBuilder.create_box(self, "ArenaFloor", Vector3(58.0, 0.5, 58.0), Vector3(0.0, -0.25, 0.0), Color(0.12, 0.12, 0.15), true, "metal_grate")
	WorldBuilder.create_box(self, "ArenaWallNorth", Vector3(58.0, 12.0, 1.0), Vector3(0.0, 6.0, -29.0), Color(0.16, 0.15, 0.19), true, "metal_grate")
	WorldBuilder.create_box(self, "ArenaWallSouth", Vector3(58.0, 12.0, 1.0), Vector3(0.0, 6.0, 29.0), Color(0.16, 0.15, 0.19), true, "metal_grate")
	WorldBuilder.create_box(self, "ArenaWallWest", Vector3(1.0, 12.0, 58.0), Vector3(-29.0, 6.0, 0.0), Color(0.16, 0.15, 0.19), true, "metal_grate")
	WorldBuilder.create_box(self, "ArenaWallEast", Vector3(1.0, 12.0, 58.0), Vector3(29.0, 6.0, 0.0), Color(0.16, 0.15, 0.19), true, "metal_grate")

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var pos := Vector3(cos(angle) * 24.0, 1.6, sin(angle) * 24.0)
		WorldBuilder.create_cylinder(self, "ArenaPylon_%02d" % i, 0.8, 3.2, pos, Color(0.23, 0.19, 0.28), true, "metal_grate")
		WorldBuilder.create_light(self, "PylonGlow_%02d" % i, pos + Vector3(0.0, 2.0, 0.0), Color(0.48, 0.16, 0.86), 1.1, 7.0)

	# Cover blocks force movement around the arena during telegraphed attacks.
	WorldBuilder.create_box(self, "ArenaCoverA", Vector3(4.0, 2.0, 3.0), Vector3(-10.0, 1.0, 9.0), Color(0.20, 0.20, 0.23), true, "metal_grate")
	WorldBuilder.create_box(self, "ArenaCoverB", Vector3(4.0, 2.0, 3.0), Vector3(10.0, 1.0, 9.0), Color(0.20, 0.20, 0.23), true, "metal_grate")

	var exit_gate: Node = ZONE_GATE_SCRIPT.new()
	exit_gate.name = "GateBackToDistrict"
	add_child(exit_gate)
	(exit_gate as Node3D).global_position = Vector3(0.0, 0.0, 26.0)
	exit_gate.call("configure", "District_1_Ruins", "from_arena", "arena_cleared", "")

func _spawn_boss(boss_id: String) -> void:
	boss_node = BOSS_SCRIPT.new()
	boss_node.name = "ArenaBoss"
	add_child(boss_node)
	(boss_node as Node3D).global_position = Vector3(0.0, 1.0, 10.0)
	boss_node.call("setup", boss_id)

func _on_boss_defeated(boss_id: String) -> void:
	if boss_id != current_boss_id:
		return
	if victory_pending:
		return
	victory_pending = true
	set_flag("arena_cleared", true)
	if boss_id == "vorgath_flayed_hound":
		set_flag("vorgath_defeated", true)
		notify("Vorgath is dead. Return to District 1; a higher-tier signature is now reachable.")
	else:
		set_flag("director_aris_thorne_defeated", true)
		notify("Sovereign of Ash collapsed. The rift source is closer than ever.")
	set_flag("lab_boss_defeated", true)
	GameState.add_item("rift_shard", 3)
	EventBus.save_requested.emit()

func _process(delta: float) -> void:
	if not victory_pending:
		return
	victory_timer += delta
	if victory_timer > 2.0 and is_instance_valid(boss_node):
		boss_node.queue_free()
		boss_node = null
