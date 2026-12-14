class_name MapBase
extends Node3D

## Shared setup for the four discrete zones.
## Maps stay small: geometry is procedural and actors are instanced by script.

const PLAYER_SCRIPT := preload("res://scripts/entities/player.gd")

var player: Node3D
var map_zone_id: String = ""
var last_picked_item: String = ""

func setup_map(
	zone_id: String,
	spawn_position: Vector3,
	spawn_yaw_degrees: float,
	music_cue: String
) -> void:
	map_zone_id = zone_id
	WorldBuilder.create_environment(self, zone_id)

	player = PLAYER_SCRIPT.new() as Node3D
	player.name = "Player"
	add_child(player)
	if player.has_method("setup"):
		player.call("setup", spawn_position, spawn_yaw_degrees)

	AudioManager.play_ambience(zone_id)
	AudioManager.play_music(music_cue)

	if not EventBus.item_picked_up.is_connected(_on_item_picked_up):
		EventBus.item_picked_up.connect(_on_item_picked_up)

func notify(text: String) -> void:
	EventBus.notification.emit(text)

func set_flag(flag: String, value: bool = true) -> void:
	GameState.set_flag(flag, value)
	EventBus.save_requested.emit()

func _on_item_picked_up(item_id: String, _amount: int) -> void:
	last_picked_item = item_id

func instance_at(script: Script, node_name: String, position: Vector3, parent: Node = null) -> Node:
	var node: Node = script.new()
	node.name = node_name
	var target: Node = parent if parent != null else self
	target.add_child(node)
	if node is Node3D:
		(node as Node3D).global_position = position
	return node

func cleanup_children_in_group(group: String) -> void:
	for child in get_children():
		if child.is_in_group(group):
			child.queue_free()
