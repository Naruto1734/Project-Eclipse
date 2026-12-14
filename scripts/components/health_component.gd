class_name HealthComponent
extends Node

## Reusable hit-point component for the player, Aberrants and bosses.
## Emits its own signals plus EventBus.health_changed for player-owned entities.

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, source: Node)
signal died(source: Node)
signal healed(amount: float)

const WEAKPOINT_MULTIPLIER: float = 1.75

var max_health: float = 100.0
var current_health: float = 100.0

var _host: Node = null
var _invulnerable_until_msec: int = 0
var _death_emitted: bool = false

func _ready() -> void:
	if _host == null:
		_host = get_parent()

func setup(max_hp: float) -> void:
	max_health = maxf(max_hp, 0.0)
	current_health = max_health
	_invulnerable_until_msec = 0
	_death_emitted = false
	_emit_health()

func take_damage(amount: float, source: Node = null, weakpoint: bool = false) -> bool:
	if amount <= 0.0 or not is_alive() or is_invulnerable():
		return false

	var final_amount: float = amount
	if weakpoint:
		final_amount *= WEAKPOINT_MULTIPLIER

	current_health = maxf(current_health - final_amount, 0.0)
	damaged.emit(final_amount, source)
	_emit_health()

	if _is_player_host():
		_play_cue("damage_grunt")
	else:
		_play_cue("damage_impact")

	if current_health <= 0.0 and not _death_emitted:
		_death_emitted = true
		var death_cue: String = "hit_weakpoint"
		if not weakpoint:
			death_cue = "hit_chitin" if _is_chitin_source(source) else "hit_flesh"
		_play_cue(death_cue, _cue_position(source))
		died.emit(source)

	return true

func heal(amount: float) -> void:
	if amount <= 0.0 or not is_alive():
		return
	var before: float = current_health
	current_health = minf(current_health + amount, max_health)
	var restored: float = current_health - before
	if restored <= 0.0:
		return
	healed.emit(restored)
	_emit_health()

func set_invulnerable(seconds: float) -> void:
	if seconds <= 0.0:
		_invulnerable_until_msec = 0
		return
	_invulnerable_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)

func is_invulnerable() -> bool:
	return Time.get_ticks_msec() < _invulnerable_until_msec

func is_alive() -> bool:
	return current_health > 0.0

func reset() -> void:
	current_health = max_health
	_invulnerable_until_msec = 0
	_death_emitted = false
	_emit_health()

func _resolve_host() -> Node:
	if is_instance_valid(_host):
		return _host
	_host = get_parent()
	return _host

func _is_player_host() -> bool:
	if is_in_group("player"):
		return true
	var host: Node = _resolve_host()
	return host != null and host.is_in_group("player")

func _is_chitin_source(source: Node) -> bool:
	if source != null:
		if _has_meta_flag(source, "chitin") or _meta_string(source, "surface_type") == "chitin":
			return true
	var host: Node = _resolve_host()
	if host != null:
		if _has_meta_flag(host, "chitin") or _meta_string(host, "surface_type") == "chitin":
			return true
		if host.is_in_group("aberrant") or host.is_in_group("boss"):
			return true
	return false

func _has_meta_flag(node: Node, key: String) -> bool:
	if node == null or not node.has_meta(key):
		return false
	var value: Variant = node.get_meta(key)
	if value is bool:
		return bool(value)
	if value is String:
		return not String(value).is_empty()
	return false

func _meta_string(node: Node, key: String) -> String:
	if node == null or not node.has_meta(key):
		return ""
	return String(node.get_meta(key))

func _cue_position(source: Node) -> Variant:
	if source is Node3D:
		return (source as Node3D).global_position
	var host: Node = _resolve_host()
	if host is Node3D:
		return (host as Node3D).global_position
	return null

func _emit_health() -> void:
	health_changed.emit(current_health, max_health)
	if not _is_player_host():
		return
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("health_changed"):
		bus.emit_signal("health_changed", current_health, max_health)

func _play_cue(cue_id: String, position: Variant = null) -> void:
	if cue_id.is_empty():
		return
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	if position is Vector3 and audio.has_method("play_3d"):
		audio.call("play_3d", cue_id, position)
	elif audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)
	elif audio.has_method("play"):
		audio.call("play", cue_id)
