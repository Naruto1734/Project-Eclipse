class_name HUD
extends CanvasLayer

const VIRTUAL_JOYSTICK_SCRIPT: GDScript = preload("res://scripts/ui/virtual_joystick.gd")
const TOUCH_LOOK_PAD_SCRIPT: GDScript = preload("res://scripts/ui/touch_look_pad.gd")
const GAME_MENU_SCRIPT: GDScript = preload("res://scripts/ui/game_menu.gd")

var _root: Control
var _health_bar: ProgressBar
var _stamina_bar: ProgressBar
var _health_label: Label
var _stamina_label: Label
var _level_label: Label
var _xp_label: Label
var _zone_label: Label
var _weapon_label: Label
var _ammo_label: Label
var _prompt_label: Label
var _notification_box: VBoxContainer
var _crosshair: Control
var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _touch_layer: Control
var _move_stick: VirtualJoystick
var _look_pad: Control
var _touch_toggle_button: Button
var _menu_button: Button
var _pause_button: Button
var _fade_rect: ColorRect
var _menu_instance: Control

var _quick_slots: Dictionary = {}
var _cooldowns: Dictionary = {
	"medkit": 0.0,
	"drink": 0.0,
	"tame": 0.0,
	"command": 0.0,
}
var _cooldown_max: Dictionary = {
	"medkit": 1.0,
	"drink": 1.0,
	"tame": 1.0,
	"command": 1.0,
}
var _touch_enabled: bool = false
var _boss_visible_until: float = 0.0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")
	_touch_enabled = OS.has_feature("mobile") or _get_input_router_touch_enabled()
	_build_ui()
	_connect_event_bus()
	_refresh_from_game_state()
	_update_touch_visibility()
	show_fade(false)

func _process(delta: float) -> void:
	_tick_cooldowns(delta)
	_sync_touch_from_router()
	if _boss_panel.visible and _boss_visible_until > 0.0 and Time.get_ticks_msec() / 1000.0 > _boss_visible_until:
		_boss_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		toggle_menu(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		open_menu(4)
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = true
	add_child(_fade_rect)

	_build_top_left()
	_build_top_center()
	_build_top_right()
	_build_bottom_center()
	_build_bottom_right()
	_build_crosshair()
	_build_notifications()
	_build_boss_bar()
	_build_touch_controls()

func _build_top_left() -> void:
	var panel := PanelContainer.new()
	panel.name = "TopLeftPanel"
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = 16.0
	panel.offset_top = 16.0
	panel.offset_right = 360.0
	panel.offset_bottom = 126.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	_health_label = Label.new()
	_health_label.text = "HEALTH 100 / 100"
	_health_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(_health_label)

	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(320, 18)
	vbox.add_child(_health_bar)

	_stamina_label = Label.new()
	_stamina_label.text = "STAMINA 100 / 100"
	_stamina_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(_stamina_label)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(320, 14)
	vbox.add_child(_stamina_bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)

	_level_label = Label.new()
	_level_label.text = "LV 1"
	row.add_child(_level_label)

	_xp_label = Label.new()
	_xp_label.text = "XP 0"
	row.add_child(_xp_label)

func _build_top_center() -> void:
	_zone_label = Label.new()
	_zone_label.name = "ZoneLabel"
	_zone_label.anchor_left = 0.5
	_zone_label.anchor_top = 0.0
	_zone_label.anchor_right = 0.5
	_zone_label.anchor_bottom = 0.0
	_zone_label.offset_left = -220.0
	_zone_label.offset_top = 18.0
	_zone_label.offset_right = 220.0
	_zone_label.offset_bottom = 48.0
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zone_label.text = "SUBWAY SAFEHOUSE"
	_zone_label.add_theme_font_size_override("font_size", 20)
	_zone_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_zone_label)

func _build_top_right() -> void:
	var panel := PanelContainer.new()
	panel.name = "TopRightPanel"
	panel.anchor_left = 1.0
	panel.anchor_top = 0.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -300.0
	panel.offset_top = 16.0
	panel.offset_right = -16.0
	panel.offset_bottom = 96.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	_weapon_label = Label.new()
	_weapon_label.text = "WEAPON: Pistol"
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_weapon_label)

	_ammo_label = Label.new()
	_ammo_label.text = "AMMO 0 / 0"
	_ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vbox.add_child(_ammo_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 6)
	vbox.add_child(buttons)

	_menu_button = Button.new()
	_menu_button.text = "MENU"
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.pressed.connect(func() -> void:
		_play_ui("ui_tap")
		toggle_menu(0)
	)
	buttons.add_child(_menu_button)

	_pause_button = Button.new()
	_pause_button.text = "SETTINGS"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(func() -> void:
		_play_ui("ui_tap")
		open_menu(4)
	)
	buttons.add_child(_pause_button)

func _build_bottom_center() -> void:
	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.anchor_left = 0.5
	_prompt_label.anchor_top = 1.0
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_bottom = 1.0
	_prompt_label.offset_left = -260.0
	_prompt_label.offset_top = -120.0
	_prompt_label.offset_right = 260.0
	_prompt_label.offset_bottom = -84.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.text = ""
	_prompt_label.visible = false
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_prompt_label)

func _build_crosshair() -> void:
	_crosshair = Control.new()
	_crosshair.name = "Crosshair"
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.offset_left = -12.0
	_crosshair.offset_top = -12.0
	_crosshair.offset_right = 12.0
	_crosshair.offset_bottom = 12.0
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(_draw_crosshair)
	_root.add_child(_crosshair)

func _draw_crosshair() -> void:
	if _crosshair == null:
		return
	var c: Vector2 = _crosshair.size * 0.5
	var col: Color = Color(1, 1, 1, 0.75)
	_crosshair.draw_line(c + Vector2(-10, 0), c + Vector2(-3, 0), col, 1.5)
	_crosshair.draw_line(c + Vector2(3, 0), c + Vector2(10, 0), col, 1.5)
	_crosshair.draw_line(c + Vector2(0, -10), c + Vector2(0, -3), col, 1.5)
	_crosshair.draw_line(c + Vector2(0, 3), c + Vector2(0, 10), col, 1.5)
	_crosshair.draw_circle(c, 1.5, col)

func _build_notifications() -> void:
	_notification_box = VBoxContainer.new()
	_notification_box.name = "Notifications"
	_notification_box.anchor_left = 0.5
	_notification_box.anchor_top = 0.0
	_notification_box.anchor_right = 0.5
	_notification_box.anchor_bottom = 0.0
	_notification_box.offset_left = -260.0
	_notification_box.offset_top = 64.0
	_notification_box.offset_right = 260.0
	_notification_box.offset_bottom = 220.0
	_notification_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notification_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	_root.add_child(_notification_box)

func _build_boss_bar() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossPanel"
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_top = 0.0
	_boss_panel.anchor_right = 0.5
	_boss_panel.anchor_bottom = 0.0
	_boss_panel.offset_left = -320.0
	_boss_panel.offset_top = 56.0
	_boss_panel.offset_right = 320.0
	_boss_panel.offset_bottom = 108.0
	_boss_panel.visible = false
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_boss_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	_boss_panel.add_child(vbox)

	_boss_name_label = Label.new()
	_boss_name_label.text = "BOSS"
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_boss_name_label)

	_boss_bar = ProgressBar.new()
	_boss_bar.min_value = 0.0
	_boss_bar.max_value = 100.0
	_boss_bar.value = 100.0
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(620, 18)
	vbox.add_child(_boss_bar)

func _build_bottom_right() -> void:
	var panel := PanelContainer.new()
	panel.name = "QuickSlotsPanel"
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -360.0
	panel.offset_top = -130.0
	panel.offset_right = -16.0
	panel.offset_bottom = -16.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_END
	panel.add_child(hbox)

	_quick_slots["medkit"] = _create_quick_slot(hbox, "MEDKIT", "Q")
	_quick_slots["drink"] = _create_quick_slot(hbox, "DRINK", "F")
	_quick_slots["tame"] = _create_quick_slot(hbox, "TAME", "T")
	_quick_slots["command"] = _create_quick_slot(hbox, "CMD", "G")

func _create_quick_slot(parent: Control, title: String, key_hint: String) -> Dictionary:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(76, 92)
	parent.add_child(slot)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	slot.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	margin.add_child(vbox)

	var name_label := Label.new()
	name_label.text = title
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(name_label)

	var count_label := Label.new()
	count_label.text = "x0"
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(count_label)

	var cooldown_label := Label.new()
	cooldown_label.text = key_hint
	cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cooldown_label.add_theme_font_size_override("font_size", 12)
	cooldown_label.modulate = Color(0.9, 0.9, 0.7, 0.9)
	vbox.add_child(cooldown_label)

	var overlay := ColorRect.new()
	overlay.name = "CooldownOverlay"
	overlay.color = Color(0, 0, 0, 0.45)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(overlay)

	return {
		"root": slot,
		"count": count_label,
		"cooldown": cooldown_label,
		"overlay": overlay,
		"key_hint": key_hint,
	}

func _build_touch_controls() -> void:
	_touch_layer = Control.new()
	_touch_layer.name = "TouchLayer"
	_touch_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_touch_layer)

	_move_stick = VIRTUAL_JOYSTICK_SCRIPT.new() as VirtualJoystick
	_move_stick.name = "MoveStick"
	_move_stick.anchor_left = 0.0
	_move_stick.anchor_top = 1.0
	_move_stick.anchor_right = 0.0
	_move_stick.anchor_bottom = 1.0
	_move_stick.offset_left = 40.0
	_move_stick.offset_top = -220.0
	_move_stick.offset_right = 220.0
	_move_stick.offset_bottom = -40.0
	_touch_layer.add_child(_move_stick)
	_move_stick.vector_changed.connect(_on_move_stick_changed)
	_move_stick.pressed_changed.connect(_on_move_stick_pressed_changed)

	# BGMI/GTA-style look pad: drag on right side to look (keeps top HUD buttons clear).
	_look_pad = TOUCH_LOOK_PAD_SCRIPT.new() as Control
	_look_pad.name = "LookPad"
	_look_pad.anchor_left = 0.35
	_look_pad.anchor_top = 0.0
	_look_pad.anchor_right = 1.0
	_look_pad.anchor_bottom = 0.78
	_look_pad.offset_left = 0.0
	_look_pad.offset_top = 150.0
	_look_pad.offset_right = 0.0
	_look_pad.offset_bottom = 0.0
	_touch_layer.add_child(_look_pad)
	if _look_pad.has_signal("look_delta"):
		_look_pad.connect("look_delta", Callable(self, "_on_look_pad_delta"))
	if _look_pad.has_signal("pressed_changed"):
		_look_pad.connect("pressed_changed", Callable(self, "_on_look_pad_pressed_changed"))

	var action_panel := VBoxContainer.new()
	action_panel.name = "TouchActions"
	action_panel.anchor_left = 1.0
	action_panel.anchor_top = 1.0
	action_panel.anchor_right = 1.0
	action_panel.anchor_bottom = 1.0
	action_panel.offset_left = -360.0
	action_panel.offset_top = -420.0
	action_panel.offset_right = -20.0
	action_panel.offset_bottom = -150.0
	action_panel.add_theme_constant_override("separation", 8)
	action_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_layer.add_child(action_panel)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	row1.alignment = BoxContainer.ALIGNMENT_END
	action_panel.add_child(row1)
	_make_touch_button(row1, "JUMP", "jump", false)
	_make_touch_button(row1, "DODGE", "dodge", true)
	_make_touch_button(row1, "RELOAD", "reload", false)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	row2.alignment = BoxContainer.ALIGNMENT_END
	action_panel.add_child(row2)
	_make_touch_button(row2, "FIRE", "fire", true)
	_make_touch_button(row2, "AIM", "aim", true)
	_make_touch_button(row2, "INTERACT", "interact", false)

	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 8)
	row3.alignment = BoxContainer.ALIGNMENT_END
	action_panel.add_child(row3)
	_make_touch_button(row3, "MEDKIT", "medkit", false)
	_make_touch_button(row3, "DRINK", "drink", false)
	_make_touch_button(row3, "WEAPON", "weapon_cycle", false)

	var row4 := HBoxContainer.new()
	row4.add_theme_constant_override("separation", 8)
	row4.alignment = BoxContainer.ALIGNMENT_END
	action_panel.add_child(row4)
	_make_touch_button(row4, "TAME", "tame", false)
	_make_touch_button(row4, "COMMAND", "command", false)
	_make_touch_button(row4, "CROUCH", "crouch", true)

	_touch_toggle_button = Button.new()
	_touch_toggle_button.name = "TouchToggle"
	_touch_toggle_button.text = "TOUCH: ON" if _touch_enabled else "TOUCH: OFF"
	_touch_toggle_button.anchor_left = 1.0
	_touch_toggle_button.anchor_top = 0.0
	_touch_toggle_button.anchor_right = 1.0
	_touch_toggle_button.anchor_bottom = 0.0
	_touch_toggle_button.offset_left = -150.0
	_touch_toggle_button.offset_top = 100.0
	_touch_toggle_button.offset_right = -16.0
	_touch_toggle_button.offset_bottom = 132.0
	_touch_toggle_button.focus_mode = Control.FOCUS_NONE
	_touch_toggle_button.pressed.connect(_on_touch_toggle_pressed)
	_root.add_child(_touch_toggle_button)

func _make_touch_button(parent: Control, label_text: String, action_name: String, hold: bool) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(96, 52)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.button_down.connect(func() -> void:
		_on_virtual_button_down(action_name, hold)
	)
	button.button_up.connect(func() -> void:
		_on_virtual_button_up(action_name, hold)
	)
	parent.add_child(button)
	return button

func _on_virtual_button_down(action_name: String, hold: bool) -> void:
	_play_ui("ui_tap")
	var router: Node = _input_router()
	if router == null:
		return
	if hold:
		router.call("press_action", action_name)
		if action_name == "fire":
			router.call("set_firing", true)
		if action_name == "aim":
			router.call("set_aiming", true)
	else:
		router.call("tap_action", action_name)

func _on_virtual_button_up(action_name: String, hold: bool) -> void:
	if not hold:
		return
	var router: Node = _input_router()
	if router == null:
		return
	router.call("release_action", action_name)
	if action_name == "fire":
		router.call("set_firing", false)
	if action_name == "aim":
		router.call("set_aiming", false)

func _on_move_stick_changed(value: Vector2) -> void:
	var router: Node = _input_router()
	if router == null:
		return
	router.call("set_move_stick", value)
	router.call("set_sprint_override", value.length() >= 0.85)

func _on_move_stick_pressed_changed(is_pressed: bool) -> void:
	if not is_pressed:
		var router: Node = _input_router()
		if router != null:
			router.call("set_move_stick", Vector2.ZERO)
			router.call("set_sprint_override", false)

func _on_look_pad_delta(delta: Vector2) -> void:
	var router: Node = _input_router()
	if router == null:
		return
	if router.has_method("add_look_delta"):
		router.call("add_look_delta", delta)

func _on_look_pad_pressed_changed(_is_pressed: bool) -> void:
	# Look pad does not force aim mode; AIM button / RMB / LT do.
	pass

func _on_touch_toggle_pressed() -> void:
	_touch_enabled = not _touch_enabled
	var router: Node = _input_router()
	if router != null:
		router.set("touch_enabled", _touch_enabled)
	_update_touch_visibility()
	_play_ui("ui_tap")

func _update_touch_visibility() -> void:
	var visible_touch: bool = _touch_enabled
	if _touch_layer != null:
		_touch_layer.visible = visible_touch
	if _move_stick != null:
		_move_stick.set_visible_by_mobile(visible_touch)
	if _look_pad != null and _look_pad.has_method("set_visible_by_mobile"):
		_look_pad.call("set_visible_by_mobile", visible_touch)
	if _touch_toggle_button != null:
		_touch_toggle_button.text = "TOUCH: ON" if visible_touch else "TOUCH: OFF"
	if visible_touch:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _sync_touch_from_router() -> void:
	# Keep HUD toggle in sync if another system changes touch_enabled.
	var router: Node = _input_router()
	if router == null:
		return
	if "touch_enabled" in router:
		var router_enabled: bool = bool(router.get("touch_enabled"))
		if router_enabled != _touch_enabled and not OS.has_feature("mobile"):
			# Don't force-disable on mobile; PC/test can sync.
			_touch_enabled = router_enabled
			_update_touch_visibility()

func _connect_event_bus() -> void:
	var bus: Node = _event_bus()
	if bus == null:
		return
	_connect_signal(bus, "health_changed", Callable(self, "_on_health_changed"))
	_connect_signal(bus, "stamina_changed", Callable(self, "_on_stamina_changed"))
	_connect_signal(bus, "ammo_changed", Callable(self, "_on_ammo_changed"))
	_connect_signal(bus, "weapon_changed", Callable(self, "_on_weapon_changed"))
	_connect_signal(bus, "inventory_changed", Callable(self, "_on_inventory_changed"))
	_connect_signal(bus, "item_picked_up", Callable(self, "_on_item_picked_up"))
	_connect_signal(bus, "notification", Callable(self, "_on_notification"))
	_connect_signal(bus, "interact_prompt_changed", Callable(self, "_on_interact_prompt_changed"))
	_connect_signal(bus, "consumable_changed", Callable(self, "_on_consumable_changed"))
	_connect_signal(bus, "effect_changed", Callable(self, "_on_effect_changed"))
	_connect_signal(bus, "boss_health_changed", Callable(self, "_on_boss_health_changed"))
	_connect_signal(bus, "boss_phase_changed", Callable(self, "_on_boss_phase_changed"))
	_connect_signal(bus, "pet_tamed", Callable(self, "_on_pet_tamed"))
	_connect_signal(bus, "pet_command_changed", Callable(self, "_on_pet_command_changed"))
	_connect_signal(bus, "zone_loaded", Callable(self, "_on_zone_loaded"))
	_connect_signal(bus, "skill_points_changed", Callable(self, "_on_skill_points_changed"))
	_connect_signal(bus, "player_leveled", Callable(self, "_on_player_leveled"))
	_connect_signal(bus, "currency_changed", Callable(self, "_on_currency_changed"))
	_connect_signal(bus, "boss_defeated", Callable(self, "_on_boss_defeated"))

func _connect_signal(bus: Node, signal_name: StringName, callable: Callable) -> void:
	if bus.has_signal(signal_name) and not bus.is_connected(signal_name, callable):
		bus.connect(signal_name, callable)

func _refresh_from_game_state() -> void:
	var gs: Node = _game_state()
	if gs == null:
		return
	var max_health: float = _get_stat("max_health", 100.0)
	var max_stamina: float = _get_stat("max_stamina", 100.0)
	_on_health_changed(max_health, max_health)
	_on_stamina_changed(max_stamina, max_stamina)
	_on_inventory_changed()
	_on_skill_points_changed(int(gs.get("skill_points") if "skill_points" in gs else 0))
	_on_player_leveled(int(gs.get("player_level") if "player_level" in gs else 1))
	var zone_id: String = str(gs.get("current_zone") if "current_zone" in gs else "Subway_SafeHouse")
	_on_zone_loaded(zone_id)
	var weapon_id: String = str(gs.get("equipped_weapon") if "equipped_weapon" in gs else "pistol")
	_on_weapon_changed(weapon_id)
	_update_quick_slot_counts()

func _on_health_changed(current: float, maximum: float) -> void:
	if _health_bar != null:
		_health_bar.max_value = maxf(maximum, 1.0)
		_health_bar.value = clampf(current, 0.0, maximum)
	if _health_label != null:
		_health_label.text = "HEALTH %d / %d" % [int(round(current)), int(round(maximum))]

func _on_stamina_changed(current: float, maximum: float) -> void:
	if _stamina_bar != null:
		_stamina_bar.max_value = maxf(maximum, 1.0)
		_stamina_bar.value = clampf(current, 0.0, maximum)
	if _stamina_label != null:
		_stamina_label.text = "STAMINA %d / %d" % [int(round(current)), int(round(maximum))]

func _on_ammo_changed(weapon_id: String, magazine: int, reserve: int) -> void:
	if _ammo_label != null:
		_ammo_label.text = "AMMO %d / %d" % [magazine, reserve]
	if _weapon_label != null and not weapon_id.is_empty():
		_weapon_label.text = "WEAPON: %s" % _display_weapon_name(weapon_id)

func _on_weapon_changed(weapon_id: String) -> void:
	if _weapon_label != null:
		_weapon_label.text = "WEAPON: %s" % _display_weapon_name(weapon_id)
	# Ammo will be pushed by weapon component; show safe default if unknown.
	if _ammo_label != null and _ammo_label.text.is_empty():
		_ammo_label.text = "AMMO - / -"

func _on_inventory_changed() -> void:
	_update_quick_slot_counts()

func _on_item_picked_up(item_id: String, amount: int) -> void:
	var item_name: String = _display_item_name(item_id)
	var suffix: String = "" if amount == 1 else " x%d" % amount
	show_notification("Picked up %s%s" % [item_name, suffix])
	_update_quick_slot_counts()

func _on_notification(text: String) -> void:
	show_notification(text)

func _on_interact_prompt_changed(text: String) -> void:
	set_prompt(text)

func _on_consumable_changed(item_id: String, cooldown_remaining: float) -> void:
	var key: String = ""
	if item_id == "medkit":
		key = "medkit"
	elif item_id == "energy_drink" or item_id == "drink":
		key = "drink"
	if key == "":
		return
	_cooldowns[key] = maxf(cooldown_remaining, 0.0)
	_cooldown_max[key] = maxf(_cooldown_max.get(key, 1.0), cooldown_remaining)
	_update_quick_slot_visual(key)

func _on_effect_changed(effect_id: String, remaining: float) -> void:
	# Show short notifications for key effects; avoid spam.
	if remaining > 0.0 and (effect_id == "heal" or effect_id == "stamina_boost" or effect_id == "speed_boost"):
		# No-op visual spam; effect timer is tracked by systems. Keep hook for completeness.
		pass
	elif remaining <= 0.0 and effect_id != "":
		# Subtle expiry notification is useful but not noisy.
		if effect_id == "stamina_boost" or effect_id == "speed_boost":
			show_notification("%s wore off" % effect_id.capitalize())

func _on_boss_health_changed(current: float, maximum: float, _form_index: int) -> void:
	if _boss_panel == null or _boss_bar == null:
		return
	_boss_panel.visible = true
	_boss_visible_until = Time.get_ticks_msec() / 1000.0 + 8.0
	_boss_bar.max_value = maxf(maximum, 1.0)
	_boss_bar.value = clampf(current, 0.0, maximum)

func _on_boss_phase_changed(boss_id: String, _form_index: int, form_name: String) -> void:
	if _boss_panel == null or _boss_name_label == null:
		return
	_boss_panel.visible = true
	_boss_visible_until = Time.get_ticks_msec() / 1000.0 + 8.0
	var boss_name: String = boss_id.capitalize().replace("_", " ")
	if form_name.strip_edges() != "":
		_boss_name_label.text = "%s — %s" % [boss_name, form_name]
	else:
		_boss_name_label.text = boss_name

func _on_boss_defeated(_boss_id: String) -> void:
	if _boss_panel != null:
		_boss_panel.visible = false

func _on_pet_tamed(pet_id: String) -> void:
	show_notification("Tamed: %s" % pet_id.capitalize().replace("_", " "))
	_update_quick_slot_counts()

func _on_pet_command_changed(command: String) -> void:
	show_notification("Pet command: %s" % command.capitalize())
	_update_quick_slot_counts()

func _on_zone_loaded(zone_id: String) -> void:
	if _zone_label != null:
		_zone_label.text = _display_zone_name(zone_id)
	# Zone changes should make sure fade is clear if router didn't call.
	show_fade(false)

func _on_skill_points_changed(points: int) -> void:
	if _xp_label != null:
		var gs: Node = _game_state()
		var xp_val: int = int(gs.get("xp")) if gs != null and "xp" in gs else 0
		_xp_label.text = "XP %d | SP %d" % [xp_val, points]

func _on_player_leveled(level: int) -> void:
	if _level_label != null:
		_level_label.text = "LV %d" % level
	show_notification("Level up! %d" % level)

func _on_currency_changed(_kind: String, _amount: int) -> void:
	# Menu shows details; HUD just keeps quick slots fresh.
	_update_quick_slot_counts()

func _update_quick_slot_counts() -> void:
	var medkit_count: int = _get_inventory_count("medkit")
	var drink_count: int = _get_inventory_count("energy_drink")
	var has_collar: bool = _get_inventory_count("neural_collar") > 0
	var pet_cmd: String = "NONE"
	var gs: Node = _game_state()
	if gs != null and "pet" in gs:
		var pet_data: Variant = gs.get("pet")
		if pet_data is Dictionary:
			var pet_dict: Dictionary = pet_data as Dictionary
			var pet_name: String = str(pet_dict.get("name", ""))
			if pet_name != "":
				pet_cmd = str(pet_dict.get("command", "Follow"))
	_set_quick_slot("medkit", medkit_count, "Q")
	_set_quick_slot("drink", drink_count, "F")
	_set_quick_slot("tame", 1 if has_collar else 0, "T")
	_set_quick_slot("command", 1 if pet_cmd != "NONE" else 0, pet_cmd.left(1) if pet_cmd != "NONE" else "G")
	# Show command name in count label for clarity.
	if _quick_slots.has("command"):
		var slot: Dictionary = _quick_slots["command"] as Dictionary
		var label: Label = slot.get("count") as Label
		if label != null:
			label.text = pet_cmd if pet_cmd != "NONE" else "NO PET"

func _set_quick_slot(key: String, count: int, hint: String) -> void:
	if not _quick_slots.has(key):
		return
	var slot: Dictionary = _quick_slots[key] as Dictionary
	var count_label: Label = slot.get("count") as Label
	var cooldown_label: Label = slot.get("cooldown") as Label
	if count_label != null:
		count_label.text = "x%d" % count
	if cooldown_label != null and _cooldowns.get(key, 0.0) <= 0.0:
		cooldown_label.text = hint

func _tick_cooldowns(delta: float) -> void:
	for key in _cooldowns.keys():
		var remaining: float = float(_cooldowns[key])
		if remaining > 0.0:
			_cooldowns[key] = maxf(0.0, remaining - delta)
			_update_quick_slot_visual(str(key))

func _update_quick_slot_visual(key: String) -> void:
	if not _quick_slots.has(key):
		return
	var slot: Dictionary = _quick_slots[key] as Dictionary
	var cooldown_label: Label = slot.get("cooldown") as Label
	var overlay: ColorRect = slot.get("overlay") as ColorRect
	var remaining: float = float(_cooldowns.get(key, 0.0))
	if cooldown_label != null:
		if remaining > 0.0:
			cooldown_label.text = "%.1fs" % remaining
		else:
			cooldown_label.text = str(slot.get("key_hint", ""))
	if overlay != null:
		overlay.visible = remaining > 0.0
		var max_cd: float = maxf(float(_cooldown_max.get(key, 1.0)), 0.001)
		var alpha: float = clampf(remaining / max_cd, 0.15, 0.6)
		overlay.color = Color(0, 0, 0, alpha)

func show_notification(text: String) -> void:
	if _notification_box == null or text.strip_edges() == "":
		return
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.modulate = Color(1.0, 0.95, 0.82, 1.0)
	label.add_theme_font_size_override("font_size", 16)
	_notification_box.add_child(label)
	# Limit stack size.
	while _notification_box.get_child_count() > 5:
		var old_child: Node = _notification_box.get_child(0)
		_notification_box.remove_child(old_child)
		old_child.queue_free()
	var tween: Tween = create_tween()
	tween.tween_interval(2.2)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void:
		if is_instance_valid(label):
			label.queue_free()
	)

func set_prompt(text: String) -> void:
	if _prompt_label == null:
		return
	var clean: String = text.strip_edges()
	_prompt_label.text = clean
	_prompt_label.visible = clean != ""

func show_fade(show: bool) -> void:
	if _fade_rect == null:
		return
	_fade_rect.visible = true
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if show:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tween.tween_property(_fade_rect, "color:a", 1.0, 0.25)
	else:
		tween.tween_property(_fade_rect, "color:a", 0.0, 0.25)

func open_menu(tab_index: int = 0) -> void:
	if _menu_instance != null and is_instance_valid(_menu_instance):
		if _menu_instance.has_method("set_tab"):
			_menu_instance.call("set_tab", tab_index)
		_menu_instance.visible = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	_menu_instance = GAME_MENU_SCRIPT.new() as Control
	if _menu_instance == null:
		return
	_menu_instance.name = "GameMenu"
	_menu_instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_instance)
	if _menu_instance.has_method("setup"):
		_menu_instance.call("setup", self, tab_index)
	elif _menu_instance.has_method("set_tab"):
		_menu_instance.call("set_tab", tab_index)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_menu() -> void:
	if _menu_instance != null and is_instance_valid(_menu_instance):
		_menu_instance.queue_free()
	_menu_instance = null
	get_tree().paused = false
	# BGMI/GTA-style: free cursor by default; player captures on RMB/aim.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_menu(tab_index: int = 0) -> void:
	if _menu_instance != null and is_instance_valid(_menu_instance) and _menu_instance.visible:
		close_menu()
	else:
		open_menu(tab_index)

func _get_inventory_count(item_id: String) -> int:
	var gs: Node = _game_state()
	if gs == null:
		return 0
	if "inventory" in gs:
		var inv: Variant = gs.get("inventory")
		if inv is Dictionary:
			var d: Dictionary = inv as Dictionary
			return int(d.get(item_id, 0))
	return 0

func _get_stat(stat_id: String, fallback: float) -> float:
	var gs: Node = _game_state()
	if gs != null and gs.has_method("get_stat"):
		var value: Variant = gs.call("get_stat", stat_id)
		if typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT:
			return float(value)
	return fallback

func _display_weapon_name(weapon_id: String) -> String:
	if weapon_id.strip_edges() == "":
		return "Unarmed"
	if ClassDB.class_exists("WeaponDatabase"):
		# Static class access in script context: use script constant load path not needed; call via expression.
		pass
	var db_script: Script = load("res://scripts/data/weapon_database.gd") as Script
	if db_script != null and db_script.has_method("get_weapon"):
		var data: Variant = db_script.call("get_weapon", weapon_id)
		if data is Dictionary:
			var dict_data: Dictionary = data as Dictionary
			return str(dict_data.get("name", weapon_id.capitalize()))
	return weapon_id.capitalize().replace("_", " ")

func _display_item_name(item_id: String) -> String:
	var db_script: Script = load("res://scripts/data/item_database.gd") as Script
	if db_script != null and db_script.has_method("get_item"):
		var data: Variant = db_script.call("get_item", item_id)
		if data is Dictionary:
			var dict_data: Dictionary = data as Dictionary
			return str(dict_data.get("name", item_id.capitalize()))
	return item_id.capitalize().replace("_", " ")

func _display_zone_name(zone_id: String) -> String:
	match zone_id:
		"Subway_SafeHouse":
			return "SUBWAY SAFEHOUSE"
		"Ashfall_Outskirts":
			return "ASHFALL OUTSKIRTS"
		"District_1_Ruins":
			return "DISTRICT 1 RUINS"
		"Lab_Checkpoint_Arena":
			return "LAB CHECKPOINT ARENA"
		_:
			return zone_id.to_upper().replace("_", " ")

func _get_input_router_touch_enabled() -> bool:
	var router: Node = _input_router()
	if router != null and "touch_enabled" in router:
		return bool(router.get("touch_enabled"))
	return false

func _play_ui(cue_id: String) -> void:
	var audio: Node = _audio_manager()
	if audio != null and audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)

func _event_bus() -> Node:
	return get_node_or_null("/root/EventBus")

func _game_state() -> Node:
	return get_node_or_null("/root/GameState")

func _input_router() -> Node:
	return get_node_or_null("/root/InputRouter")

func _audio_manager() -> Node:
	return get_node_or_null("/root/AudioManager")
