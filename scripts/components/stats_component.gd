class_name StatsComponent
extends Node

## GameState-backed stats with timed additive buffs.

const DEFAULT_STATS: Dictionary = {
	"max_health": 100.0,
	"move_speed": 5.5,
	"sprint_speed": 8.5,
	"max_stamina": 100.0,
	"stamina_regen": 12.0,
	"damage_multiplier": 1.0,
	"armor": 0.0,
	"reload_speed": 1.0,
	"tame_power": 1.0,
}

const UI_EMIT_INTERVAL: float = 0.25

var base_stats: Dictionary = {}
var active_buffs: Array[Dictionary] = []

var _ui_accumulator: float = 0.0

func _ready() -> void:
	configure_from_player_state()

func configure_from_player_state() -> void:
	base_stats.clear()
	var game_state: Node = get_node_or_null("/root/GameState")
	var can_read_state: bool = game_state != null and game_state.has_method("get_stat")
	for stat_id in DEFAULT_STATS.keys():
		var value: float = float(DEFAULT_STATS[stat_id])
		if can_read_state:
			value = float(game_state.call("get_stat", String(stat_id)))
		base_stats[String(stat_id)] = value

func get_stat(stat_id: String) -> float:
	var value: float = float(base_stats.get(stat_id, DEFAULT_STATS.get(stat_id, 0.0)))
	for buff in active_buffs:
		if String(buff.get("stat_id", "")) == stat_id:
			value += float(buff.get("amount", 0.0))
	return value

func apply_buff(stat_id: String, amount: float, duration_seconds: float) -> void:
	if stat_id.is_empty() or duration_seconds <= 0.0:
		return
	active_buffs.append({
		"stat_id": stat_id,
		"amount": amount,
		"remaining": duration_seconds,
	})
	_play_cue("buff_activated")
	_emit_effect(stat_id, duration_seconds)

func _process(delta: float) -> void:
	if active_buffs.is_empty() or not is_inside_tree():
		return

	_ui_accumulator += delta
	var emit_tick: bool = _ui_accumulator >= UI_EMIT_INTERVAL
	if emit_tick:
		_ui_accumulator = 0.0

	for i in range(active_buffs.size() - 1, -1, -1):
		var buff: Dictionary = active_buffs[i]
		var stat_id: String = String(buff.get("stat_id", ""))
		var remaining: float = float(buff.get("remaining", 0.0)) - delta
		buff["remaining"] = remaining
		if remaining <= 0.0:
			active_buffs.remove_at(i)
			_play_cue("buff_expiring")
			_emit_effect(stat_id, 0.0)
		elif emit_tick:
			_emit_effect(stat_id, remaining)

	if active_buffs.is_empty():
		_ui_accumulator = 0.0

func _emit_effect(effect_id: String, remaining: float) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("effect_changed"):
		bus.emit_signal("effect_changed", effect_id, remaining)

func _play_cue(cue_id: String) -> void:
	if cue_id.is_empty():
		return
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio == null:
		return
	if audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)
	elif audio.has_method("play"):
		audio.call("play", cue_id)
