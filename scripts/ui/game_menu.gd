class_name GameMenu
extends Control

const ITEM_DB_PATH: String = "res://scripts/data/item_database.gd"
const PRODUCT_DB_PATH: String = "res://scripts/data/product_database.gd"
const WEAPON_DB_PATH: String = "res://scripts/data/weapon_database.gd"

var _hud: Node
var _tab_bar: TabBar
var _panels: Array[Control] = []
var _status_label: Label
var _skill_points_label: Label
var _currency_label: Label
var _settings_touch_toggle: CheckButton
var _sfx_slider: HSlider
var _music_slider: HSlider
var _ambience_slider: HSlider
var _voice_slider: HSlider

var _skill_list: VBoxContainer
var _player_gear_box: VBoxContainer
var _pet_gear_box: VBoxContainer
var _store_box: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_refresh_all()

func setup(hud: Node, tab_index: int = 0) -> void:
	_hud = hud
	set_tab(tab_index)

func set_tab(tab_index: int) -> void:
	if _tab_bar == null:
		return
	var idx: int = clampi(tab_index, 0, max(0, _tab_bar.tab_count - 1))
	_tab_bar.current_tab = idx
	_show_tab(idx)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.05, 0.06, 0.94)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -560.0
	panel.offset_top = -320.0
	panel.offset_right = 560.0
	panel.offset_bottom = 320.0
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "FIELD MENU"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.modulate = Color(0.9, 0.85, 0.7, 1)
	header.add_child(_status_label)

	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)

	_tab_bar = TabBar.new()
	_tab_bar.tab_alignment = TabBar.ALIGNMENT_LEFT
	_tab_bar.add_tab("Skill Points")
	_tab_bar.add_tab("Player Gear")
	_tab_bar.add_tab("Pet Gear")
	_tab_bar.add_tab("Custom Store")
	_tab_bar.add_tab("Settings")
	_tab_bar.tab_changed.connect(_on_tab_changed)
	root_vbox.add_child(_tab_bar)

	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 24)
	root_vbox.add_child(info_row)

	_skill_points_label = Label.new()
	_skill_points_label.text = "Skill Points: 0"
	info_row.add_child(_skill_points_label)

	_currency_label = Label.new()
	_currency_label.text = "Credits: 0  Scrap: 0"
	info_row.add_child(_currency_label)

	var content := PanelContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(content)

	var content_margin := MarginContainer.new()
	content_margin.add_theme_constant_override("margin_left", 10)
	content_margin.add_theme_constant_override("margin_right", 10)
	content_margin.add_theme_constant_override("margin_top", 10)
	content_margin.add_theme_constant_override("margin_bottom", 10)
	content.add_child(content_margin)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_child(stack)

	_panels.clear()
	_panels.append(_build_skill_tab(stack))
	_panels.append(_build_player_gear_tab(stack))
	_panels.append(_build_pet_gear_tab(stack))
	_panels.append(_build_store_tab(stack))
	_panels.append(_build_settings_tab(stack))

	for i in range(_panels.size()):
		var p: Control = _panels[i]
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.visible = i == 0

func _build_scroll_panel(parent: Control) -> Dictionary:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(vbox)
	return {"panel": panel, "vbox": vbox}

func _build_skill_tab(parent: Control) -> Control:
	var built: Dictionary = _build_scroll_panel(parent)
	var panel: Control = built["panel"] as Control
	_skill_list = built["vbox"] as VBoxContainer

	var hint := Label.new()
	hint.text = "Allocate skill points to Kaelen's core attributes. Changes save into GameState."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_list.add_child(hint)
	return panel

func _build_player_gear_tab(parent: Control) -> Control:
	var built: Dictionary = _build_scroll_panel(parent)
	var panel: Control = built["panel"] as Control
	_player_gear_box = built["vbox"] as VBoxContainer
	var hint := Label.new()
	hint.text = "Equip armor and upgrade your active weapon. Gear is applied through GameState."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_player_gear_box.add_child(hint)
	return panel

func _build_pet_gear_tab(parent: Control) -> Control:
	var built: Dictionary = _build_scroll_panel(parent)
	var panel: Control = built["panel"] as Control
	_pet_gear_box = built["vbox"] as VBoxContainer
	var hint := Label.new()
	hint.text = "Manage your tamed Aberrant companion. Equip pet gear from inventory."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pet_gear_box.add_child(hint)
	return panel

func _build_store_tab(parent: Control) -> Control:
	var built: Dictionary = _build_scroll_panel(parent)
	var panel: Control = built["panel"] as Control
	_store_box = built["vbox"] as VBoxContainer

	var banner := Label.new()
	banner.text = "CUSTOM STORE — NO ADS. Purchases use local StoreManager hooks only."
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.modulate = Color(0.75, 1.0, 0.8, 1.0)
	banner.add_theme_font_size_override("font_size", 18)
	_store_box.add_child(banner)

	var note := Label.new()
	note.text = "No forced ads, no rewarded ads, no ad callbacks. This is a custom in-game purchase/catalog screen."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_store_box.add_child(note)
	return panel

func _build_settings_tab(parent: Control) -> Control:
	var built: Dictionary = _build_scroll_panel(parent)
	var panel: Control = built["panel"] as Control
	var box: VBoxContainer = built["vbox"] as VBoxContainer

	var gfx_label := Label.new()
	gfx_label.text = "Graphics Preset"
	gfx_label.add_theme_font_size_override("font_size", 20)
	box.add_child(gfx_label)

	var gfx_row := HBoxContainer.new()
	gfx_row.add_theme_constant_override("separation", 8)
	box.add_child(gfx_row)
	_add_gfx_button(gfx_row, "Low")
	_add_gfx_button(gfx_row, "Medium")
	_add_gfx_button(gfx_row, "High")

	var audio_label := Label.new()
	audio_label.text = "Audio"
	audio_label.add_theme_font_size_override("font_size", 20)
	box.add_child(audio_label)

	_sfx_slider = _add_volume_slider(box, "SFX", "SFX")
	_music_slider = _add_volume_slider(box, "Music", "Music")
	_ambience_slider = _add_volume_slider(box, "Ambience", "Ambience")
	_voice_slider = _add_volume_slider(box, "Voice", "Voice")

	var controls_label := Label.new()
	controls_label.text = "Controls"
	controls_label.add_theme_font_size_override("font_size", 20)
	box.add_child(controls_label)

	_settings_touch_toggle = CheckButton.new()
	_settings_touch_toggle.text = "Enable touch controls (PC test toggle)"
	_settings_touch_toggle.focus_mode = Control.FOCUS_NONE
	_settings_touch_toggle.button_pressed = _is_touch_enabled()
	_settings_touch_toggle.toggled.connect(_on_touch_toggled)
	box.add_child(_settings_touch_toggle)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	box.add_child(save_row)

	var save_btn := Button.new()
	save_btn.text = "Save Game"
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.pressed.connect(_on_save_pressed)
	save_row.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.text = "Load Game"
	load_btn.focus_mode = Control.FOCUS_NONE
	load_btn.pressed.connect(_on_load_pressed)
	save_row.add_child(load_btn)

	var delete_btn := Button.new()
	delete_btn.text = "Delete Save"
	delete_btn.focus_mode = Control.FOCUS_NONE
	delete_btn.pressed.connect(_on_delete_save_pressed)
	save_row.add_child(delete_btn)

	var note := Label.new()
	note.text = "Low/Medium/High adjust runtime scalable settings. Texture import sizes and baked AO are editor/manual steps."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(0.85, 0.85, 0.85, 1)
	box.add_child(note)
	return panel

func _add_gfx_button(parent: Control, preset_name: String) -> void:
	var btn := Button.new()
	btn.text = preset_name
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func() -> void:
		_on_graphics_preset_pressed(preset_name)
	)
	parent.add_child(btn)

func _add_volume_slider(parent: Control, label_text: String, bus_name: String) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(120, 0)
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(280, 0)
	slider.value = _get_bus_volume(bus_name)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(value: float) -> void:
		_on_volume_changed(bus_name, value)
	)
	row.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(48, 0)
	value_label.text = str(int(round(slider.value * 100))) + "%"
	row.add_child(value_label)

	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = str(int(round(value * 100))) + "%"
	)
	return slider

func _on_tab_changed(tab_index: int) -> void:
	_play_ui("ui_tap")
	_show_tab(tab_index)
	_refresh_tab(tab_index)

func _show_tab(tab_index: int) -> void:
	for i in range(_panels.size()):
		var p: Control = _panels[i]
		p.visible = i == tab_index

func _refresh_all() -> void:
	_refresh_header()
	_refresh_skills()
	_refresh_player_gear()
	_refresh_pet_gear()
	_refresh_store()
	_refresh_settings()

func _refresh_tab(tab_index: int) -> void:
	_refresh_header()
	match tab_index:
		0:
			_refresh_skills()
		1:
			_refresh_player_gear()
		2:
			_refresh_pet_gear()
		3:
			_refresh_store()
		4:
			_refresh_settings()

func _refresh_header() -> void:
	var gs: Node = _game_state()
	var skill_points: int = 0
	var credits: int = 0
	var scrap: int = 0
	if gs != null:
		if "skill_points" in gs:
			skill_points = int(gs.get("skill_points"))
		if "currency" in gs and gs.get("currency") is Dictionary:
			var currency: Dictionary = gs.get("currency") as Dictionary
			credits = int(currency.get("credits", 0))
			scrap = int(currency.get("scrap", 0))
	if _skill_points_label != null:
		_skill_points_label.text = "Skill Points: %d" % skill_points
	if _currency_label != null:
		_currency_label.text = "Credits: %d  Scrap: %d" % [credits, scrap]

func _clear_children(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _refresh_skills() -> void:
	if _skill_list == null:
		return
	# Keep first hint label, rebuild rest.
	var children: Array = _skill_list.get_children()
	for i in range(children.size()):
		if i == 0:
			continue
		var child: Node = children[i] as Node
		_skill_list.remove_child(child)
		child.queue_free()

	var gs: Node = _game_state()
	var skills: Dictionary = {}
	var skill_points: int = 0
	if gs != null:
		if "skills" in gs and gs.get("skills") is Dictionary:
			skills = (gs.get("skills") as Dictionary).duplicate(true)
		if "skill_points" in gs:
			skill_points = int(gs.get("skill_points"))

	var defs: Array[Dictionary] = [
		{"id": "vitality", "name": "Vitality", "desc": "Max health and survivability."},
		{"id": "endurance", "name": "Endurance", "desc": "Stamina pool and recovery."},
		{"id": "focus", "name": "Focus", "desc": "Weapon damage and combat control."},
		{"id": "handling", "name": "Handling", "desc": "Reload speed and weapon handling."},
		{"id": "taming", "name": "Taming", "desc": "Neural resonance and pet effectiveness."},
	]

	for def in defs:
		var row_panel := PanelContainer.new()
		_skill_list.add_child(row_panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(left)

		var rank: int = int(skills.get(def["id"], 0))
		var name_label := Label.new()
		name_label.text = "%s  (Rank %d)" % [str(def["name"]), rank]
		name_label.add_theme_font_size_override("font_size", 18)
		left.add_child(name_label)

		var desc_label := Label.new()
		desc_label.text = str(def["desc"])
		desc_label.modulate = Color(0.85, 0.85, 0.85, 1)
		left.add_child(desc_label)

		var allocate_btn := Button.new()
		allocate_btn.text = "Allocate"
		allocate_btn.focus_mode = Control.FOCUS_NONE
		allocate_btn.disabled = skill_points <= 0
		allocate_btn.pressed.connect(func() -> void:
			_on_allocate_skill_pressed(str(def["id"]))
		)
		row.add_child(allocate_btn)

func _on_allocate_skill_pressed(skill_id: String) -> void:
	var gs: Node = _game_state()
	if gs == null or not gs.has_method("allocate_skill"):
		_show_status("Skill system unavailable.")
		_play_ui("ui_error")
		return
	var ok: bool = bool(gs.call("allocate_skill", skill_id))
	if ok:
		_play_ui("ui_skill_allocate")
		_show_status("Allocated %s." % skill_id.capitalize())
	else:
		_play_ui("ui_error")
		_show_status("Cannot allocate %s." % skill_id.capitalize())
	_refresh_header()
	_refresh_skills()

func _refresh_player_gear() -> void:
	if _player_gear_box == null:
		return
	var children: Array = _player_gear_box.get_children()
	for i in range(children.size()):
		if i == 0:
			continue
		var child: Node = children[i] as Node
		_player_gear_box.remove_child(child)
		child.queue_free()

	var gs: Node = _game_state()
	var player_gear: Dictionary = {}
	var inventory: Dictionary = {}
	var equipped_weapon: String = "pistol"
	if gs != null:
		if "player_gear" in gs and gs.get("player_gear") is Dictionary:
			player_gear = gs.get("player_gear") as Dictionary
		if "inventory" in gs and gs.get("inventory") is Dictionary:
			inventory = gs.get("inventory") as Dictionary
		if "equipped_weapon" in gs:
			equipped_weapon = str(gs.get("equipped_weapon"))

	var slots: Array[String] = ["vest", "helmet", "boots"]
	for slot_name in slots:
		var panel := PanelContainer.new()
		_player_gear_box.add_child(panel)
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		panel.add_child(vbox)

		var equipped_id: String = str(player_gear.get(slot_name, ""))
		var equipped_name: String = _item_name_or_none(equipped_id)
		var title := Label.new()
		title.text = "%s: %s" % [slot_name.capitalize(), equipped_name]
		title.add_theme_font_size_override("font_size", 18)
		vbox.add_child(title)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vbox.add_child(row)

		var unequip_btn := Button.new()
		unequip_btn.text = "Unequip"
		unequip_btn.focus_mode = Control.FOCUS_NONE
		unequip_btn.disabled = equipped_id == ""
		unequip_btn.pressed.connect(func() -> void:
			_on_equip_player_gear(slot_name, "")
		)
		row.add_child(unequip_btn)

		for item_id in _get_owned_gear_ids_for_slot("player", slot_name, inventory):
			var item_btn := Button.new()
			item_btn.text = "Equip %s" % _display_item_name(item_id)
			item_btn.focus_mode = Control.FOCUS_NONE
			item_btn.pressed.connect(func() -> void:
				_on_equip_player_gear(slot_name, item_id)
			)
			row.add_child(item_btn)

	_add_weapon_upgrade_section(_player_gear_box, equipped_weapon)

func _add_weapon_upgrade_section(parent: VBoxContainer, equipped_weapon: String) -> void:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Weapon Upgrade"
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	var weapon_name: String = _display_weapon_name(equipped_weapon)
	var level: int = _get_weapon_upgrade_level(equipped_weapon)
	var desc := Label.new()
	desc.text = "Equipped: %s  |  Upgrade Level: %d  |  Cost: 150 credits + 3 scrap" % [weapon_name, level]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(desc)

	var btn := Button.new()
	btn.text = "Upgrade %s" % weapon_name
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func() -> void:
		_on_upgrade_weapon_pressed(equipped_weapon)
	)
	vbox.add_child(btn)

func _get_weapon_upgrade_level(weapon_id: String) -> int:
	var gs: Node = _game_state()
	if gs == null:
		return 0
	if "weapon_upgrades" in gs and gs.get("weapon_upgrades") is Dictionary:
		var upgrades: Dictionary = gs.get("weapon_upgrades") as Dictionary
		return int(upgrades.get(weapon_id, 0))
	return 0

func _on_upgrade_weapon_pressed(weapon_id: String) -> void:
	var gs: Node = _game_state()
	if gs == null:
		_play_ui("ui_error")
		_show_status("Game state unavailable.")
		return
	if weapon_id.strip_edges() == "" or weapon_id == "neural_tamer":
		_play_ui("ui_error")
		_show_status("This weapon cannot be upgraded.")
		return
	var credits: int = 0
	var scrap: int = 0
	if "currency" in gs and gs.get("currency") is Dictionary:
		var currency: Dictionary = gs.get("currency") as Dictionary
		credits = int(currency.get("credits", 0))
		scrap = int(currency.get("scrap", 0))
	if credits < 150 or scrap < 3:
		_play_ui("ui_error")
		_show_status("Need 150 credits and 3 scrap.")
		return
	var spent_credits: bool = false
	var spent_scrap: bool = false
	if gs.has_method("spend_currency"):
		spent_credits = bool(gs.call("spend_currency", "credits", 150))
		if spent_credits:
			spent_scrap = bool(gs.call("spend_currency", "scrap", 3))
			if not spent_scrap:
				# Refund credits if scrap spend fails.
				if gs.has_method("add_currency"):
					gs.call("add_currency", "credits", 150)
	if not (spent_credits and spent_scrap):
		_play_ui("ui_error")
		_show_status("Upgrade failed.")
		_refresh_header()
		return

	if "weapon_upgrades" in gs and gs.get("weapon_upgrades") is Dictionary:
		var upgrades: Dictionary = (gs.get("weapon_upgrades") as Dictionary).duplicate(true)
		upgrades[weapon_id] = int(upgrades.get(weapon_id, 0)) + 1
		gs.set("weapon_upgrades", upgrades)
	else:
		# Fallback: try a direct dictionary property set.
		var upgrades_fallback: Dictionary = {weapon_id: 1}
		gs.set("weapon_upgrades", upgrades_fallback)

	_play_ui("ui_upgrade")
	_show_status("Upgraded %s." % _display_weapon_name(weapon_id))
	_emit_simple_bus("inventory_changed")
	_emit_simple_bus("currency_changed", ["credits", _get_currency_amount("credits")])
	_refresh_header()
	_refresh_player_gear()

func _on_equip_player_gear(slot_name: String, item_id: String) -> void:
	var gs: Node = _game_state()
	if gs == null or not gs.has_method("equip_gear"):
		_play_ui("ui_error")
		_show_status("Gear system unavailable.")
		return
	var ok: bool = bool(gs.call("equip_gear", "player", slot_name, item_id))
	if ok:
		_play_ui("ui_gear_equip")
		_show_status("Player %s updated." % slot_name)
	else:
		_play_ui("ui_error")
		_show_status("Could not equip %s." % slot_name)
	_refresh_player_gear()

func _refresh_pet_gear() -> void:
	if _pet_gear_box == null:
		return
	var children: Array = _pet_gear_box.get_children()
	for i in range(children.size()):
		if i == 0:
			continue
		var child: Node = children[i] as Node
		_pet_gear_box.remove_child(child)
		child.queue_free()

	var gs: Node = _game_state()
	var pet: Dictionary = {}
	var pet_gear: Dictionary = {}
	var inventory: Dictionary = {}
	if gs != null:
		if "pet" in gs and gs.get("pet") is Dictionary:
			pet = gs.get("pet") as Dictionary
		if "pet_gear" in gs and gs.get("pet_gear") is Dictionary:
			pet_gear = gs.get("pet_gear") as Dictionary
		if "inventory" in gs and gs.get("inventory") is Dictionary:
			inventory = gs.get("inventory") as Dictionary

	var pet_name: String = str(pet.get("name", ""))
	var panel := PanelContainer.new()
	_pet_gear_box.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var status := Label.new()
	if pet_name == "":
		status.text = "No tamed Aberrant companion. Weaken and tame an Ash-Pup to equip pet gear."
	else:
		status.text = "Companion: %s  |  Command: %s" % [pet_name, str(pet.get("command", "Follow"))]
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 18)
	vbox.add_child(status)

	if pet_name == "":
		return

	var slots: Array[String] = ["collar", "claws", "pack"]
	for slot_name in slots:
		var slot_panel := PanelContainer.new()
		_pet_gear_box.add_child(slot_panel)
		var slot_vbox := VBoxContainer.new()
		slot_vbox.add_theme_constant_override("separation", 4)
		slot_panel.add_child(slot_vbox)

		var equipped_id: String = str(pet_gear.get(slot_name, ""))
		var title := Label.new()
		title.text = "%s: %s" % [slot_name.capitalize(), _item_name_or_none(equipped_id)]
		title.add_theme_font_size_override("font_size", 16)
		slot_vbox.add_child(title)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		slot_vbox.add_child(row)

		var unequip_btn := Button.new()
		unequip_btn.text = "Unequip"
		unequip_btn.focus_mode = Control.FOCUS_NONE
		unequip_btn.disabled = equipped_id == ""
		unequip_btn.pressed.connect(func() -> void:
			_on_equip_pet_gear(slot_name, "")
		)
		row.add_child(unequip_btn)

		for item_id in _get_owned_gear_ids_for_slot("pet", slot_name, inventory):
			var item_btn := Button.new()
			item_btn.text = "Equip %s" % _display_item_name(item_id)
			item_btn.focus_mode = Control.FOCUS_NONE
			item_btn.pressed.connect(func() -> void:
				_on_equip_pet_gear(slot_name, item_id)
			)
			row.add_child(item_btn)

func _on_equip_pet_gear(slot_name: String, item_id: String) -> void:
	var gs: Node = _game_state()
	if gs == null or not gs.has_method("equip_gear"):
		_play_ui("ui_error")
		_show_status("Gear system unavailable.")
		return
	var ok: bool = bool(gs.call("equip_gear", "pet", slot_name, item_id))
	if ok:
		_play_ui("ui_gear_equip")
		_show_status("Pet %s updated." % slot_name)
	else:
		_play_ui("ui_error")
		_show_status("Could not equip pet %s." % slot_name)
	_refresh_pet_gear()
	_refresh_header()

func _refresh_store() -> void:
	if _store_box == null:
		return
	# Keep first two labels, rebuild products.
	var children: Array = _store_box.get_children()
	for i in range(children.size()):
		if i < 2:
			continue
		var child: Node = children[i] as Node
		_store_box.remove_child(child)
		child.queue_free()

	var products: Array = _get_all_products()
	if products.is_empty():
		var empty := Label.new()
		empty.text = "No products available."
		_store_box.add_child(empty)
		return

	var store: Node = _store_manager()
	for entry in products:
		if not (entry is Dictionary):
			continue
		var product: Dictionary = entry as Dictionary
		var product_id: String = str(product.get("id", ""))
		if product_id == "":
			continue

		var panel := PanelContainer.new()
		_store_box.add_child(panel)
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		panel.add_child(hbox)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(left)

		var name_label := Label.new()
		name_label.text = str(product.get("name", product_id))
		name_label.add_theme_font_size_override("font_size", 18)
		left.add_child(name_label)

		var desc := Label.new()
		desc.text = str(product.get("description", ""))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.modulate = Color(0.88, 0.88, 0.88, 1)
		left.add_child(desc)

		var price_label := Label.new()
		price_label.text = "Price: %d %s" % [int(product.get("price", 0)), str(product.get("currency", "credits"))]
		left.add_child(price_label)

		var owned: bool = false
		if store != null and store.has_method("is_owned"):
			owned = bool(store.call("is_owned", product_id))

		var buy_btn := Button.new()
		buy_btn.text = "Owned" if owned else "Buy"
		buy_btn.disabled = owned
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.pressed.connect(func() -> void:
			_on_buy_pressed(product_id)
		)
		hbox.add_child(buy_btn)

func _on_buy_pressed(product_id: String) -> void:
	var store: Node = _store_manager()
	if store == null or not store.has_method("purchase"):
		_play_ui("ui_error")
		_show_status("Store unavailable.")
		return
	var ok: bool = bool(store.call("purchase", product_id))
	if ok:
		_play_ui("ui_purchase_confirm")
		_show_status("Purchase complete.")
	else:
		_play_ui("ui_error")
		_show_status("Purchase failed.")
	_refresh_header()
	_refresh_store()
	_refresh_player_gear()
	_refresh_pet_gear()

func _refresh_settings() -> void:
	if _settings_touch_toggle != null:
		_settings_touch_toggle.button_pressed = _is_touch_enabled()
	if _sfx_slider != null:
		_sfx_slider.value = _get_bus_volume("SFX")
	if _music_slider != null:
		_music_slider.value = _get_bus_volume("Music")
	if _ambience_slider != null:
		_ambience_slider.value = _get_bus_volume("Ambience")
	if _voice_slider != null:
		_voice_slider.value = _get_bus_volume("Voice")

func _on_graphics_preset_pressed(preset_name: String) -> void:
	var gsm: Node = _graphics_settings_manager()
	if gsm == null or not gsm.has_method("set_preset_by_name"):
		_play_ui("ui_error")
		_show_status("Graphics settings unavailable.")
		return
	gsm.call("set_preset_by_name", preset_name)
	_play_ui("ui_tap")
	_show_status("Graphics preset: %s" % preset_name)

func _on_volume_changed(bus_name: String, value: float) -> void:
	var audio: Node = _audio_manager()
	if audio != null and audio.has_method("set_bus_volume"):
		audio.call("set_bus_volume", bus_name, value)

func _on_touch_toggled(pressed: bool) -> void:
	var router: Node = _input_router()
	if router != null:
		router.set("touch_enabled", pressed)
		if router.has_method("reset_touch"):
			router.call("reset_touch")
	var hud: Node = _get_hud()
	if hud != null and hud.has_method("_update_touch_visibility"):
		# Internal helper exists in our HUD; safe to call.
		hud.call("_update_touch_visibility")
	_play_ui("ui_tap")
	_show_status("Touch controls %s." % ("enabled" if pressed else "disabled"))

func _on_save_pressed() -> void:
	var sm: Node = _save_manager()
	if sm == null or not sm.has_method("save_game"):
		_play_ui("ui_error")
		_show_status("Save system unavailable.")
		return
	var ok: bool = bool(sm.call("save_game"))
	if ok:
		_play_ui("ui_tap")
		_show_status("Game saved.")
	else:
		_play_ui("ui_error")
		_show_status("Save failed.")

func _on_load_pressed() -> void:
	var sm: Node = _save_manager()
	if sm == null or not sm.has_method("load_game"):
		_play_ui("ui_error")
		_show_status("Save system unavailable.")
		return
	var ok: bool = bool(sm.call("load_game"))
	if ok:
		_play_ui("ui_tap")
		_show_status("Save loaded. Re-enter zone to fully apply world state.")
		_refresh_all()
	else:
		_play_ui("ui_error")
		_show_status("Load failed.")

func _on_delete_save_pressed() -> void:
	var sm: Node = _save_manager()
	if sm == null or not sm.has_method("delete_save"):
		_play_ui("ui_error")
		_show_status("Save system unavailable.")
		return
	var ok: bool = bool(sm.call("delete_save"))
	if ok:
		_play_ui("ui_tap")
		_show_status("Save deleted.")
	else:
		_play_ui("ui_error")
		_show_status("No save to delete.")

func _on_close_pressed() -> void:
	_play_ui("ui_tap")
	var hud: Node = _get_hud()
	if hud != null and hud.has_method("close_menu"):
		hud.call("close_menu")
		return
	get_tree().paused = false
	queue_free()

func _get_owned_gear_ids_for_slot(kind: String, slot_name: String, inventory: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var all_items: Dictionary = _get_all_items()
	for item_id_variant in all_items.keys():
		var item_id: String = str(item_id_variant)
		var data_variant: Variant = all_items[item_id_variant]
		if not (data_variant is Dictionary):
			continue
		var data: Dictionary = data_variant as Dictionary
		if str(data.get("category", "")) != "gear":
			continue
		if str(data.get("gear_slot", "")) != slot_name:
			continue
		if not _gear_matches_kind(kind, item_id, data):
			continue
		# Show if owned in inventory or equipped already.
		var count: int = int(inventory.get(item_id, 0))
		if count > 0 or _is_item_equipped(kind, slot_name, item_id):
			result.append(item_id)
	return result

func _gear_matches_kind(kind: String, item_id: String, data: Dictionary) -> bool:
	# Convention: pet gear ids start with pet_ or category hints; allow explicit kind key if present.
	if data.has("gear_kind"):
		return str(data.get("gear_kind", "")) == kind
	if kind == "pet":
		return item_id.begins_with("pet_") or item_id.begins_with("collar") or item_id.begins_with("fang") or item_id.begins_with("pack")
	# Player gear by default.
	return not (item_id.begins_with("pet_") or item_id.begins_with("collar") or item_id.begins_with("fang") or item_id.begins_with("pack"))

func _is_item_equipped(kind: String, slot_name: String, item_id: String) -> bool:
	var gs: Node = _game_state()
	if gs == null:
		return false
	var key: String = "player_gear" if kind == "player" else "pet_gear"
	if key in gs and gs.get(key) is Dictionary:
		var gear: Dictionary = gs.get(key) as Dictionary
		return str(gear.get(slot_name, "")) == item_id
	return false

func _get_all_items() -> Dictionary:
	var script: Script = load(ITEM_DB_PATH) as Script
	if script != null and script.has_method("all_items"):
		var result: Variant = script.call("all_items")
		if result is Dictionary:
			return result as Dictionary
	return {}

func _get_all_products() -> Array:
	var script: Script = load(PRODUCT_DB_PATH) as Script
	if script != null and script.has_method("all_products"):
		var result: Variant = script.call("all_products")
		if result is Dictionary:
			return (result as Dictionary).values()
		if result is Array:
			return result as Array
	var store: Node = _store_manager()
	if store != null and store.has_method("get_products"):
		var from_store: Variant = store.call("get_products")
		if from_store is Array:
			return from_store as Array
	return []

func _display_item_name(item_id: String) -> String:
	if item_id == "":
		return "None"
	var script: Script = load(ITEM_DB_PATH) as Script
	if script != null and script.has_method("get_item"):
		var result: Variant = script.call("get_item", item_id)
		if result is Dictionary:
			return str((result as Dictionary).get("name", item_id.capitalize()))
	return item_id.capitalize().replace("_", " ")

func _display_weapon_name(weapon_id: String) -> String:
	var script: Script = load(WEAPON_DB_PATH) as Script
	if script != null and script.has_method("get_weapon"):
		var result: Variant = script.call("get_weapon", weapon_id)
		if result is Dictionary:
			return str((result as Dictionary).get("name", weapon_id.capitalize()))
	return weapon_id.capitalize().replace("_", " ")

func _item_name_or_none(item_id: String) -> String:
	if item_id.strip_edges() == "":
		return "None"
	return _display_item_name(item_id)

func _get_currency_amount(kind: String) -> int:
	var gs: Node = _game_state()
	if gs != null and "currency" in gs and gs.get("currency") is Dictionary:
		var currency: Dictionary = gs.get("currency") as Dictionary
		return int(currency.get(kind, 0))
	return 0

func _get_bus_volume(bus_name: String) -> float:
	var audio: Node = _audio_manager()
	if audio != null and audio.has_method("get_bus_volume"):
		return float(audio.call("get_bus_volume", bus_name))
	return 1.0

func _is_touch_enabled() -> bool:
	var router: Node = _input_router()
	if router != null and "touch_enabled" in router:
		return bool(router.get("touch_enabled"))
	return OS.has_feature("mobile")

func _emit_simple_bus(signal_name: StringName, args: Array = []) -> void:
	var bus: Node = _event_bus()
	if bus == null or not bus.has_signal(signal_name):
		return
	match args.size():
		0:
			bus.emit_signal(signal_name)
		1:
			bus.emit_signal(signal_name, args[0])
		2:
			bus.emit_signal(signal_name, args[0], args[1])
		3:
			bus.emit_signal(signal_name, args[0], args[1], args[2])
		_:
			pass

func _show_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text
	var bus: Node = _event_bus()
	if bus != null and bus.has_signal("notification"):
		# Avoid double notification when caller also shows; only status label here.
		pass

func _play_ui(cue_id: String) -> void:
	var audio: Node = _audio_manager()
	if audio != null and audio.has_method("play_2d"):
		audio.call("play_2d", cue_id)

func _get_hud() -> Node:
	if _hud != null and is_instance_valid(_hud):
		return _hud
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var nodes: Array[Node] = tree.get_nodes_in_group("hud")
	if nodes.size() > 0:
		return nodes[0]
	return get_parent()

func _game_state() -> Node:
	return get_node_or_null("/root/GameState")

func _event_bus() -> Node:
	return get_node_or_null("/root/EventBus")

func _audio_manager() -> Node:
	return get_node_or_null("/root/AudioManager")

func _graphics_settings_manager() -> Node:
	return get_node_or_null("/root/GraphicsSettingsManager")

func _save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")

func _store_manager() -> Node:
	return get_node_or_null("/root/StoreManager")

func _input_router() -> Node:
	return get_node_or_null("/root/InputRouter")
