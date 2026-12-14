class_name TitleScreen
extends Control

const GAME_MENU_SCRIPT: GDScript = preload("res://scripts/ui/game_menu.gd")

var _continue_button: Button
var _menu_instance: Control
var _status_label: Label
var _bg_rift_color: Color = Color(0.43, 0.12, 0.62, 0.85)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_continue_state()
	_play_title_music()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_delta: float) -> void:
	# Keep continue state in sync (e.g. after settings/save actions).
	if _continue_button != null:
		var should_enable: bool = _has_save()
		if _continue_button.disabled == should_enable:
			_continue_button.disabled = not should_enable

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.03, 0.04, 1.0)
	add_child(bg)

	var gradient_top := ColorRect.new()
	gradient_top.name = "GradientTop"
	gradient_top.anchor_left = 0.0
	gradient_top.anchor_top = 0.0
	gradient_top.anchor_right = 1.0
	gradient_top.anchor_bottom = 0.45
	gradient_top.color = Color(0.10, 0.05, 0.12, 0.9)
	gradient_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gradient_top)

	var gradient_bottom := ColorRect.new()
	gradient_bottom.name = "GradientBottom"
	gradient_bottom.anchor_left = 0.0
	gradient_bottom.anchor_top = 0.45
	gradient_bottom.anchor_right = 1.0
	gradient_bottom.anchor_bottom = 1.0
	gradient_bottom.color = Color(0.02, 0.02, 0.03, 1.0)
	gradient_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gradient_bottom)

	var rift_art := Control.new()
	rift_art.name = "RiftArt"
	rift_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	rift_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rift_art.draw.connect(_draw_rift_art.bind(rift_art))
	add_child(rift_art)
	rift_art.queue_redraw()

	var content := MarginContainer.new()
	content.name = "Content"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_theme_constant_override("margin_left", 80)
	content.add_theme_constant_override("margin_right", 80)
	content.add_theme_constant_override("margin_top", 70)
	content.add_theme_constant_override("margin_bottom", 60)
	add_child(content)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	content.add_child(vbox)

	var eyebrow := Label.new()
	eyebrow.text = "NEW VERIDIA // RIFT EVENT"
	eyebrow.modulate = Color(0.8, 0.7, 0.9, 0.9)
	eyebrow.add_theme_font_size_override("font_size", 16)
	vbox.add_child(eyebrow)

	var title := Label.new()
	title.text = "PROJECT ECLIPSE"
	title.add_theme_font_size_override("font_size", 72)
	title.modulate = Color(0.95, 0.93, 0.9, 1.0)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "THE ASHFALL BREACH"
	subtitle.add_theme_font_size_override("font_size", 30)
	subtitle.modulate = Color(0.78, 0.52, 0.95, 1.0)
	vbox.add_child(subtitle)

	var tagline := Label.new()
	tagline.text = "A gritty 3D action-survival RPG. Hunt Aberrants. Tame the broken. Uncover the breach."
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.custom_minimum_size = Vector2(700, 0)
	tagline.modulate = Color(0.86, 0.84, 0.82, 0.95)
	vbox.add_child(tagline)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	vbox.add_child(spacer)

	var button_panel := PanelContainer.new()
	button_panel.custom_minimum_size = Vector2(360, 0)
	button_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vbox.add_child(button_panel)

	var button_margin := MarginContainer.new()
	button_margin.add_theme_constant_override("margin_left", 16)
	button_margin.add_theme_constant_override("margin_right", 16)
	button_margin.add_theme_constant_override("margin_top", 16)
	button_margin.add_theme_constant_override("margin_bottom", 16)
	button_panel.add_child(button_margin)

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	button_margin.add_child(buttons)

	var new_game_btn := Button.new()
	new_game_btn.text = "New Game"
	new_game_btn.custom_minimum_size = Vector2(320, 44)
	new_game_btn.focus_mode = Control.FOCUS_NONE
	new_game_btn.pressed.connect(_on_new_game_pressed)
	new_game_btn.mouse_entered.connect(func() -> void: _play_ui("ui_hover"))
	buttons.add_child(new_game_btn)

	_continue_button = Button.new()
	_continue_button.text = "Continue"
	_continue_button.custom_minimum_size = Vector2(320, 44)
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.pressed.connect(_on_continue_pressed)
	_continue_button.mouse_entered.connect(func() -> void: _play_ui("ui_hover"))
	buttons.add_child(_continue_button)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.custom_minimum_size = Vector2(320, 44)
	settings_btn.focus_mode = Control.FOCUS_NONE
	settings_btn.pressed.connect(_on_settings_pressed)
	settings_btn.mouse_entered.connect(func() -> void: _play_ui("ui_hover"))
	buttons.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Quit"
	quit_btn.custom_minimum_size = Vector2(320, 44)
	quit_btn.focus_mode = Control.FOCUS_NONE
	quit_btn.pressed.connect(_on_quit_pressed)
	quit_btn.mouse_entered.connect(func() -> void: _play_ui("ui_hover"))
	buttons.add_child(quit_btn)

	var footer_spacer := Control.new()
	footer_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(footer_spacer)

	_status_label = Label.new()
	_status_label.text = "Alpha 1.0  |  No ads  |  PC + Touch controls"
	_status_label.modulate = Color(0.75, 0.75, 0.75, 0.9)
	vbox.add_child(_status_label)

	var version_label := Label.new()
	version_label.text = "Alpha 1.0"
	version_label.anchor_left = 1.0
	version_label.anchor_top = 1.0
	version_label.anchor_right = 1.0
	version_label.anchor_bottom = 1.0
	version_label.offset_left = -140.0
	version_label.offset_top = -40.0
	version_label.offset_right = -20.0
	version_label.offset_bottom = -12.0
	version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version_label.modulate = Color(0.8, 0.8, 0.8, 0.8)
	add_child(version_label)

func _draw_rift_art(control: Control) -> void:
	var size: Vector2 = control.size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var center: Vector2 = Vector2(size.x * 0.72, size.y * 0.42)

	# Ground haze bands.
	for i in range(6):
		var y: float = size.y * (0.45 + float(i) * 0.07)
		var alpha: float = 0.08 - float(i) * 0.01
		control.draw_line(Vector2(0.0, y), Vector2(size.x, y + 18.0), Color(0.25, 0.12, 0.35, maxf(alpha, 0.02)), 2.0, true)

	# Rift glow.
	for i in range(8):
		var t: float = float(i) / 7.0
		var radius: float = lerpf(180.0, 20.0, t)
		var col: Color = Color(0.45, 0.12, 0.75, lerpf(0.02, 0.18, 1.0 - t))
		control.draw_circle(center, radius, col)

	# Jagged rift crack.
	var points: PackedVector2Array = PackedVector2Array([
		center + Vector2(-30, -220),
		center + Vector2(-10, -140),
		center + Vector2(-45, -80),
		center + Vector2(-5, -20),
		center + Vector2(-35, 60),
		center + Vector2(5, 120),
		center + Vector2(-15, 220),
		center + Vector2(20, 260),
	])
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		control.draw_line(a, b, Color(0.85, 0.55, 1.0, 0.75), 4.0, true)
		control.draw_line(a + Vector2(6, 0), b + Vector2(2, 0), Color(0.25, 0.05, 0.35, 0.6), 10.0, true)

	# Side fractures.
	var branches: Array[PackedVector2Array] = [
		PackedVector2Array([center + Vector2(-10, -120), center + Vector2(90, -170), center + Vector2(150, -150)]),
		PackedVector2Array([center + Vector2(-20, -30), center + Vector2(-130, -10), center + Vector2(-190, 30)]),
		PackedVector2Array([center + Vector2(-5, 80), center + Vector2(100, 120), center + Vector2(170, 110)]),
		PackedVector2Array([center + Vector2(-10, 150), center + Vector2(-120, 190), center + Vector2(-170, 240)]),
	]
	for branch in branches:
		for i in range(branch.size() - 1):
			control.draw_line(branch[i], branch[i + 1], Color(0.72, 0.38, 0.95, 0.45), 2.0, true)

	# Ash motes.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1337
	for i in range(90):
		var p: Vector2 = Vector2(rng.randf_range(size.x * 0.25, size.x * 0.98), rng.randf_range(size.y * 0.05, size.y * 0.95))
		var alpha: float = rng.randf_range(0.05, 0.22)
		control.draw_circle(p, rng.randf_range(1.0, 2.8), Color(0.85, 0.75, 0.9, alpha))

func _on_new_game_pressed() -> void:
	_play_ui("ui_tap")
	_set_status("Starting new game...")
	var gs: Node = _game_state()
	if gs != null and gs.has_method("reset_to_defaults"):
		gs.call("reset_to_defaults")
	var router: Node = _zone_router()
	if router != null and router.has_method("goto_zone"):
		router.call("goto_zone", "Subway_SafeHouse", "intro")
	queue_free()

func _on_continue_pressed() -> void:
	_play_ui("ui_tap")
	if not _has_save():
		_play_ui("ui_error")
		_set_status("No save found.")
		_refresh_continue_state()
		return
	var sm: Node = _save_manager()
	var loaded: bool = false
	if sm != null and sm.has_method("load_game"):
		loaded = bool(sm.call("load_game"))
	if not loaded:
		_play_ui("ui_error")
		_set_status("Failed to load save.")
		return
	var gs: Node = _game_state()
	var zone_id: String = "Subway_SafeHouse"
	if gs != null and "current_zone" in gs:
		var current_zone: String = str(gs.get("current_zone"))
		if current_zone.strip_edges() != "":
			zone_id = current_zone
	var router: Node = _zone_router()
	if router != null and router.has_method("goto_zone"):
		router.call("goto_zone", zone_id, "continue")
	queue_free()

func _on_settings_pressed() -> void:
	_play_ui("ui_tap")
	_open_settings_menu()

func _on_quit_pressed() -> void:
	_play_ui("ui_tap")
	get_tree().quit()

func _open_settings_menu() -> void:
	if _menu_instance != null and is_instance_valid(_menu_instance):
		_menu_instance.visible = true
		if _menu_instance.has_method("set_tab"):
			_menu_instance.call("set_tab", 4)
		return
	_menu_instance = GAME_MENU_SCRIPT.new() as Control
	if _menu_instance == null:
		return
	_menu_instance.name = "TitleSettingsMenu"
	_menu_instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_instance)
	if _menu_instance.has_method("setup"):
		_menu_instance.call("setup", self, 4)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_menu() -> void:
	# Compatibility with GameMenu close behavior when opened from title.
	if _menu_instance != null and is_instance_valid(_menu_instance):
		_menu_instance.queue_free()
	_menu_instance = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_continue_state()

func open_menu(tab_index: int = 4) -> void:
	_open_settings_menu()
	if _menu_instance != null and _menu_instance.has_method("set_tab"):
		_menu_instance.call("set_tab", tab_index)

func _refresh_continue_state() -> void:
	if _continue_button == null:
		return
	_continue_button.disabled = not _has_save()

func _has_save() -> bool:
	var sm: Node = _save_manager()
	if sm != null and sm.has_method("has_save"):
		return bool(sm.call("has_save"))
	return false

func _play_title_music() -> void:
	var audio: Node = _audio_manager()
	if audio != null and audio.has_method("play_music"):
		audio.call("play_music", "music_title", 1.0)

func _set_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text

func _play_ui(cue_id: String) -> void:
	var audio: Node = _audio_manager()
	if audio != null and audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)

func _game_state() -> Node:
	return get_node_or_null("/root/GameState")

func _save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")

func _zone_router() -> Node:
	return get_node_or_null("/root/ZoneRouter")

func _audio_manager() -> Node:
	return get_node_or_null("/root/AudioManager")
