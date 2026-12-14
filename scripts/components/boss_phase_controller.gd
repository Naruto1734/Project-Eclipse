class_name BossPhaseController
extends Node

## Modular multi-form boss health, phase transitions and attack requests.

signal phase_changed(boss_id: String, form_index: int, form_name: String)
signal attack_requested(attack_name: String)
signal defeated(boss_id: String)

const TRANSITION_SECONDS: float = 1.0
const ATTACK_COOLDOWN_MSEC: int = 2200

var boss_id: String = ""
var forms: Array[Dictionary] = []
var form_index: int = 0
var current_health: float = 0.0
var max_health: float = 0.0
var is_transitioning: bool = false

var _loot: Array = []
var _defeated: bool = false
var _transition_timer: Timer = null
var _attack_ready_msec: int = 0

func setup(boss_id: String) -> void:
	self.boss_id = boss_id
	forms.clear()
	_defeated = false
	is_transitioning = false
	form_index = 0
	_attack_ready_msec = 0
	_loot.clear()

	var data: Dictionary = BossDatabase.get_boss(boss_id)
	var raw_forms: Array = BossDatabase.get_forms(boss_id)
	if raw_forms.is_empty():
		raw_forms = data.get("forms", []) as Array
	for form in raw_forms:
		if form is Dictionary:
			forms.append((form as Dictionary).duplicate(true))

	var loot: Variant = data.get("loot", [])
	if loot is Array:
		_loot = (loot as Array).duplicate(true)

	if forms.is_empty():
		forms.append({"name": boss_id, "health": 100.0})
	_apply_form(0, false)
	_emit_eventbus("boss_phase_changed", boss_id, form_index, _form_name())
	_emit_health()

func take_damage(amount: float) -> void:
	if _defeated or is_transitioning or forms.is_empty() or amount <= 0.0:
		return

	current_health = maxf(current_health - amount, 0.0)
	_emit_health()

	var form: Dictionary = forms[form_index]
	var threshold: float = maxf(float(form.get("phase_threshold", 0.0)), 0.0)
	if threshold > 0.0 and current_health <= max_health * threshold:
		_begin_transition()
		return
	if current_health <= 0.0:
		if form_index + 1 < forms.size():
			_begin_transition()
		else:
			_finish_defeat()

func get_current_form() -> Dictionary:
	if forms.is_empty() or form_index < 0 or form_index >= forms.size():
		return {}
	return forms[form_index].duplicate(true)

func request_attack() -> void:
	if _defeated or is_transitioning or forms.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if now < _attack_ready_msec:
		return
	_attack_ready_msec = now + ATTACK_COOLDOWN_MSEC

	var telegraph: String = String(forms[form_index].get("telegraph_cue", "boss_charge_windup"))
	if telegraph.is_empty():
		telegraph = "boss_charge_windup"
	_play_cue(telegraph)
	attack_requested.emit(telegraph)

func is_defeated() -> bool:
	return _defeated

func _apply_form(index: int, emit_local: bool) -> void:
	form_index = index
	var form: Dictionary = forms[index]
	max_health = maxf(float(form.get("health", 100.0)), 1.0)
	current_health = max_health
	if emit_local:
		phase_changed.emit(boss_id, form_index, _form_name())

func _form_name() -> String:
	if forms.is_empty() or form_index < 0 or form_index >= forms.size():
		return ""
	return String(forms[form_index].get("name", ""))

func _begin_transition() -> void:
	if is_transitioning or _defeated:
		return
	is_transitioning = true

	var form: Dictionary = forms[form_index]
	var cue: String = String(form.get("transition_cue", ""))
	if cue.is_empty():
		cue = "boss_form2_mutate" if form_index == 0 else "boss_form3_awaken"
	_play_cue(cue)
	phase_changed.emit(boss_id, form_index, _form_name())

	if _transition_timer != null and is_instance_valid(_transition_timer):
		_transition_timer.stop()
		_transition_timer.queue_free()
	var timer := Timer.new()
	timer.name = "PhaseTransitionTimer"
	timer.one_shot = true
	timer.wait_time = TRANSITION_SECONDS
	timer.timeout.connect(_on_transition_finished)
	add_child(timer)
	_transition_timer = timer
	timer.start()

func _on_transition_finished() -> void:
	if _transition_timer != null and is_instance_valid(_transition_timer):
		_transition_timer.queue_free()
	_transition_timer = null
	if not is_transitioning or _defeated:
		return

	var next_index: int = form_index + 1
	if next_index >= forms.size():
		_finish_defeat()
		return

	_apply_form(next_index, false)
	current_health = max_health
	is_transitioning = false

	_emit_eventbus("boss_phase_changed", boss_id, form_index, _form_name())
	_emit_health()
	_play_cue("boss_roar")

func _finish_defeat() -> void:
	if _defeated:
		return
	_defeated = true
	is_transitioning = false
	current_health = 0.0
	if _transition_timer != null and is_instance_valid(_transition_timer):
		_transition_timer.stop()
		_transition_timer.queue_free()
	_transition_timer = null

	_play_cue("boss_defeat")
	_play_cue("boss_loot_fanfare")
	defeated.emit(boss_id)
	_emit_eventbus("boss_defeated", boss_id)
	_emit_health()
	_grant_loot()

func _grant_loot() -> void:
	if _loot.is_empty():
		return
	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state == null or not game_state.has_method("add_item"):
		return
	for entry in _loot:
		var item_id: String = ""
		var amount: int = 1
		if entry is Dictionary:
			item_id = String((entry as Dictionary).get("id", (entry as Dictionary).get("item_id", "")))
			amount = maxi(int((entry as Dictionary).get("amount", 1)), 1)
		elif entry is String:
			item_id = String(entry)
		if not item_id.is_empty():
			game_state.call("add_item", item_id, amount)

func _emit_health() -> void:
	_emit_eventbus("boss_health_changed", current_health, max_health, form_index)

func _emit_eventbus(signal_name: String, arg1: Variant, arg2: Variant = null, arg3: Variant = null) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus == null or not bus.has_signal(signal_name):
		return
	match signal_name:
		"boss_phase_changed":
			bus.emit_signal(signal_name, arg1, arg2, arg3)
		"boss_health_changed":
			bus.emit_signal(signal_name, arg1, arg2, arg3)
		"boss_defeated":
			bus.emit_signal(signal_name, arg1)
		_:
			pass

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
