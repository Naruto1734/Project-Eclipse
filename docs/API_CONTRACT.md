# Alpha 1.0 API contract

All implementation files must match these signatures. This document is the shared contract between independently authored subsystems.

## Autoload order

`EventBus`, `GameState`, `AssetManifest`, `AssetPackLoader`, `MaterialPresetBank`, `AudioDatabase`, `AudioManager`, `GraphicsSettingsManager`, `StoreManager`, `SaveManager`, `InputRouter`, `ZoneRouter`.

## Build asset autoloads

```gdscript
# AssetManifest (scripts/autoload/asset_manifest.gd)
func tier_name(index: int) -> String
func current_tier() -> String
func surfaces_for_zone(zone_id: String) -> Array
func get_texture(surface: String, tier: String = "", zone_id: String = "") -> Texture2D
func get_normal_texture(surface: String, tier: String = "") -> Texture2D
func get_ao_texture(surface: String, tier: String = "") -> Texture2D
func get_audio_stream(cue_id: String) -> AudioStream
func get_zone_scene(zone_id: String) -> PackedScene
func get_audio_pack_for_zone(zone_id: String) -> String
func get_bank_paths(tier: String = "", kind: String = "") -> Array
func instantiate_zone_assets(zone_id: String, parent: Node) -> Node
func report() -> Dictionary

# AssetPackLoader (scripts/autoload/asset_pack_loader.gd)
func load_config() -> Dictionary
func get_packs(tier: String = "", kind: String = "") -> Array
func is_pack_available(path: String) -> bool
func get_pack_info(path: String) -> Dictionary
func get_audio_pack_paths(zone_id: String = "") -> Array
func report() -> Dictionary

# MaterialPresetBank (scripts/autoload/material_preset_bank.gd)
func apply_to_scene(root: Node, zone_id: String = "", force: bool = false) -> void
func get_material(surface: String, tier: String = "", zone_id: String = "") -> StandardMaterial3D
func report() -> Dictionary
```

## EventBus signals

```gdscript
health_changed(current: float, maximum: float)
stamina_changed(current: float, maximum: float)
ammo_changed(weapon_id: String, magazine: int, reserve: int)
weapon_changed(weapon_id: String)
inventory_changed()
item_picked_up(item_id: String, amount: int)
notification(text: String)
quest_stage_changed(stage: String)
zone_transition_started(zone_id: String)
zone_loaded(zone_id: String)
boss_phase_changed(boss_id: String, form_index: int, form_name: String)
boss_health_changed(current: float, maximum: float, form_index: int)
boss_defeated(boss_id: String)
pet_tamed(pet_id: String)
pet_command_changed(command: String)
skill_points_changed(points: int)
player_leveled(level: int)
currency_changed(kind: String, amount: int)
purchase_completed(product_id: String)
interact_prompt_changed(text: String)
consumable_changed(item_id: String, cooldown_remaining: float)
effect_changed(effect_id: String, remaining: float)
save_requested()
settings_changed()
```

Emit only what is needed; listeners must tolerate missing state.

## GameState (`scripts/autoload/game_state.gd`)

Properties: `current_zone: String`, `player_level: int`, `xp: int`, `skill_points: int`, `skills: Dictionary`, `inventory: Dictionary`, `currency: Dictionary`, `owned_weapons: Array`, `equipped_weapon: String`, `weapon_upgrades: Dictionary`, `attachments: Dictionary`, `player_gear: Dictionary`, `pet_gear: Dictionary`, `pet: Dictionary`, `progression: Dictionary`.

```gdscript
func reset_to_defaults() -> void
func add_item(item_id: String, amount: int = 1) -> bool
func has_item(item_id: String, amount: int = 1) -> bool
func remove_item(item_id: String, amount: int = 1) -> bool
func consume_item(item_id: String) -> bool
func add_currency(kind: String, amount: int) -> void
func spend_currency(kind: String, amount: int) -> bool
func add_xp(amount: int) -> void
func allocate_skill(skill_id: String) -> bool
func get_stat(stat_id: String) -> float
func is_weapon_owned(weapon_id: String) -> bool
func unlock_weapon(weapon_id: String) -> void
func equip_weapon(weapon_id: String) -> bool
func equip_gear(kind: String, slot: String, item_id: String) -> bool
func set_flag(flag: String, value: bool = true) -> void
func get_flag(flag: String, default_value: bool = false) -> bool
func to_dict() -> Dictionary
func from_dict(data: Dictionary) -> void
```

`get_stat` must support at least `max_health`, `move_speed`, `sprint_speed`, `max_stamina`, `stamina_regen`, `damage_multiplier`, `armor`, `reload_speed`, `tame_power`.

## InputRouter (`scripts/autoload/input_router.gd`)

```gdscript
var move_vector: Vector2
var aim_vector: Vector2
var aim_screen_position: Vector2
var aiming: bool
var firing: bool

func set_move_stick(value: Vector2) -> void
func set_aim_stick(value: Vector2) -> void
func set_aiming(value: bool) -> void
func set_firing(value: bool) -> void
func set_aim_screen_position(value: Vector2) -> void
func set_sprint_override(value: bool) -> void
func press_action(action: String) -> void
func release_action(action: String) -> void
func tap_action(action: String) -> void
func is_action_pressed(action: String) -> bool
func get_move_vector() -> Vector2
func get_aim_vector() -> Vector2
func reset_touch() -> void
```

Virtual buttons call `press_action`/`release_action`; virtual sticks call the setters. Keyboard/mouse remain native InputMap actions.

## ZoneRouter (`scripts/core/zone_router.gd`, autoloaded)

```gdscript
const ZONE_SCENES := {
    "Subway_SafeHouse": "res://scenes/maps/subway_safe_house.tscn",
    "Ashfall_Outskirts": "res://scenes/maps/ashfall_outskirts.tscn",
    "District_1_Ruins": "res://scenes/maps/district_1_ruins.tscn",
    "Lab_Checkpoint_Arena": "res://scenes/maps/lab_checkpoint_arena.tscn",
}

var current_zone_id: String
var current_zone_node: Node
var is_transitioning: bool

func goto_zone(zone_id: String, spawn_tag: String = "") -> void
func reload_zone() -> void
func get_zone_scene_path(zone_id: String) -> String
```

The incoming map root may implement `setup(spawn_tag: String)`. Stop 3D audio and `queue_free()` the previous map before instantiating the next.

## WorldBuilder (`scripts/core/world_builder.gd`)

`class_name WorldBuilder`

```gdscript
static func make_material(color: Color, metallic: float = 0.0, roughness: float = 0.8, emission: Color = Color.BLACK) -> StandardMaterial3D
static func create_box(parent: Node, name: String, size: Vector3, pos: Vector3, color: Color, collide: bool = true, surface_type: String = "concrete", rotation_degrees: Vector3 = Vector3.ZERO) -> Node3D
static func create_cylinder(parent: Node, name: String, radius: float, height: float, pos: Vector3, color: Color, collide: bool = true, surface_type: String = "concrete") -> Node3D
static func create_room(parent: Node, name: String, size: Vector3, center: Vector3, color: Color, surface_type: String = "concrete") -> Node3D
static func create_light(parent: Node, name: String, pos: Vector3, color: Color, energy: float, range: float = 0.0) -> Node3D
static func create_environment(parent: Node, zone_id: String) -> WorldEnvironment
static func create_ramp(parent: Node, name: String, size: Vector3, pos: Vector3, tilt_degrees: float, color: Color, surface_type: String = "concrete") -> Node3D
static func create_debris(parent: Node, name: String, center: Vector3, count: int, radius: float, colors: Array) -> Node3D
```

Every collidable surface must carry `set_meta("surface_type", value)` so footsteps can detect it. Mesh children are named `Mesh`; shape children are named `Shape`.

## Audio

### AudioDatabase (`scripts/autoload/audio_database.gd`)

```gdscript
func has_cue(cue_id: String) -> bool
func get_entry(cue_id: String) -> Dictionary
func get_all_cues() -> Array
func get_ambience_for_zone(zone_id: String) -> String
func get_music_for_zone(zone_id: String) -> String
```

Entry keys: `bus`, `volume_db`, `pitch_jitter`, `cooldown`, `max_voices`, `files: Array`, `synth: Dictionary`.

Synth keys: `duration`, `freq`, `waveform` (`sine|square|saw|noise|harmonic|impact`), `noise`, `attack`, `decay`, `sustain`, `release`, `sweep_to`, `loop`. Missing synth keys use safe defaults.

### AudioManager (`scripts/autoload/audio_manager.gd`)

```gdscript
func play(cue_id: String, position: Variant = null, volume_db_override: Variant = null, pitch_scale_override: Variant = null, bus_override: String = "") -> void
func play_2d(cue_id: String, volume_db_override: Variant = null, pitch_scale_override: Variant = null) -> void
func play_3d(cue_id: String, position: Vector3, volume_db_override: Variant = null, pitch_scale_override: Variant = null) -> void
func play_ambience(zone_id: String) -> void
func stop_ambience() -> void
func play_music(cue_id: String, fade_seconds: float = 1.0) -> void
func stop_music(fade_seconds: float = 1.0) -> void
func play_voice(cue_id: String) -> void
func stop_all_3d_sources() -> void
func set_bus_volume(bus_name: String, linear_volume: float) -> void
func get_bus_volume(bus_name: String) -> float
```

Buses: `Master`, `SFX`, `Ambience`, `Voice`, `Music`. Repeated sounds require `randf_range` pitch jitter, volume jitter, cooldown and voice caps. 3D voices use `AudioStreamPlayer3D` with attenuation.

Canonical cue IDs (all must exist in `AudioDatabase`):

- Footsteps: `footstep_<surface>_<gait>` where surface is `concrete`, `wet_asphalt`, `metal_grate`, `wood_floor`, `dirt_rubble`, `water_puddle` and gait is `walk`, `sprint`, `crouch`.
- Movement/status: `dodge_cloth`, `dodge_impact`, `jump_takeoff`, `jump_land`, `stamina_pant`, `serum_pulse`.
- Interactions: `locker_creak`, `locker_latch`, `door_groan`, `door_slam`, `chest_wood_pop`, `chest_metal_pop`, `pickup_ammo`, `pickup_medkit`, `pickup_drink`, `keycard_unlock`, `gate_unlock`, `zone_transition`.
- Combat: `gun_pistol_fire`, `gun_smg_fire`, `gun_shotgun_fire`, `gun_ar_fire`, `gun_sniper_fire`, `gun_dry_click`, `reload_mag_release`, `reload_slide_rack`, `bullet_whiz`, `ricochet_metal`, `ricochet_concrete`, `hit_flesh`, `hit_chitin`, `hit_headshot`, `hit_weakpoint`, `tamer_dart`, `tamer_lock`.
- Consumables/status: `bandage_rip`, `bandage_wrap`, `medkit_zip`, `medkit_heal`, `drink_crack`, `drink_gulp`, `buff_activated`, `buff_expiring`, `low_hp_heartbeat`, `damage_grunt`, `damage_impact`.
- Monsters/pets: `ashpup_skitter`, `ashpup_breath`, `ashpup_growl`, `aberrant_skitter`, `aberrant_growl`, `weakened_telegraph`, `stunned_telegraph`, `collar_launch`, `collar_lock_hum`, `tame_success`, `pet_happy_chirp`, `pet_follow_ack`, `pet_attack_ack`, `pet_guard_ack`, `pet_attack`, `pet_hurt`.
- Bosses: `boss_footfall`, `boss_ground_shake`, `boss_roar`, `boss_charge_windup`, `boss_form2_mutate`, `boss_form3_awaken`, `boss_defeat`, `boss_loot_fanfare`.
- UI: `ui_hover`, `ui_tap`, `ui_skill_allocate`, `ui_gear_equip`, `ui_upgrade`, `ui_error`, `ui_purchase_confirm`.
- Ambience/music: `amb_subway`, `amb_outskirts`, `amb_district`, `amb_arena`, `music_title`, `music_safehouse`, `music_exploration`, `music_combat`, `music_boss`.
- Voice/story: `voice_opening`, `voice_kaelen_wake`, `voice_malakor`, `voice_serum`, `story_stinger`.

## Static databases (`class_name`, no autoload)

```gdscript
class_name ItemDatabase
static func get_item(id: String) -> Dictionary
static func all_items() -> Dictionary
static func is_consumable(id: String) -> bool

class_name WeaponDatabase
static func get_weapon(id: String) -> Dictionary
static func all_weapons() -> Dictionary
static func order(id: String) -> int

class_name BossDatabase
static func get_boss(id: String) -> Dictionary
static func get_forms(id: String) -> Array
static func all_bosses() -> Dictionary

class_name ProductDatabase
static func get_product(id: String) -> Dictionary
static func all_products() -> Dictionary
```

Weapon keys: `id`, `name`, `magazine`, `reserve`, `damage`, `fire_rate`, `reload_time`, `spread`, `range`, `ammo_item`, `pellets`, `sound`, `type`, `order`.

Item keys: `id`, `name`, `category`, `stack`, `heal`, `effect`, `duration`, `gear_slot`, `stats`, `description`.

Boss keys: `id`, `name`, `forms: Array[Dictionary]` with form keys `name`, `health`, `damage`, `speed`, `telegraph_cue`, `attack_cue`, `transition_cue`, `phase_threshold`; plus `loot: Array`.

Product keys: `id`, `name`, `category`, `price`, `currency`, `description`, `grants: Dictionary`, `flags: Array`.

## Managers

```gdscript
# GraphicsSettingsManager
enum Preset { LOW, MEDIUM, HIGH }
func set_preset_by_name(preset_name: String) -> void
func get_preset_name() -> String
func apply_preset(preset: int) -> void
func cycle_preset() -> void
func get_preset_report() -> Dictionary
func to_dict() -> Dictionary
func from_dict(data: Dictionary) -> void

# SaveManager
const SAVE_PATH := "user://eclipse_alpha1_save.json"
func save_game() -> bool
func load_game() -> bool
func delete_save() -> bool
func has_save() -> bool
func autosave() -> void

# StoreManager
func get_products() -> Array
func get_product(product_id: String) -> Dictionary
func purchase(product_id: String) -> bool
func is_owned(product_id: String) -> bool
func grant_product(product_id: String) -> void
func initialize_billing() -> void
func to_dict() -> Dictionary
func from_dict(data: Dictionary) -> void
```

## Components

```gdscript
# HealthComponent
signal health_changed(current: float, maximum: float)
signal damaged(amount: float, source: Node)
signal died(source: Node)
signal healed(amount: float)
func setup(max_hp: float) -> void
func take_damage(amount: float, source: Node = null, weakpoint: bool = false) -> bool
func heal(amount: float) -> void
func set_invulnerable(seconds: float) -> void
func is_invulnerable() -> bool
func is_alive() -> bool
func reset() -> void

# StatsComponent
func configure_from_player_state() -> void
func get_stat(stat_id: String) -> float
func apply_buff(stat_id: String, amount: float, duration_seconds: float) -> void

# InventoryComponent
func add_item(item_id: String, amount: int = 1) -> int
func remove_item(item_id: String, amount: int = 1) -> bool
func has_item(item_id: String, amount: int = 1) -> bool
func to_dict() -> Dictionary
func from_dict(data: Dictionary) -> void

# WeaponComponent
signal weapon_changed(weapon_id: String)
signal ammo_changed(weapon_id: String, magazine: int, reserve: int)
func setup(owner: Node3D, weapon_id: String) -> void
func try_fire() -> bool
func start_reload() -> bool
func set_weapon(weapon_id: String) -> bool
func cycle_weapon(direction: int = 1) -> void
func add_ammo(item_id: String, amount: int) -> void
func can_fire() -> bool

# PetAI
func setup(host: CharacterBody3D, player: Node3D) -> void
func set_command(next_command: String) -> void
func cycle_command() -> String
func command_target(target: Node3D) -> void

# BossPhaseController
signal phase_changed(boss_id: String, form_index: int, form_name: String)
signal attack_requested(attack_name: String)
signal defeated(boss_id: String)
func setup(boss_id: String) -> void
func take_damage(amount: float) -> void
func get_current_form() -> Dictionary
func request_attack() -> void
func is_defeated() -> bool
```

WeaponComponent owner contract: owner implements `get_muzzle_position() -> Vector3`, `get_aim_direction() -> Vector3`, and `get_ignore_body() -> Node`.

## Entities and maps

```gdscript
# Player
func setup(spawn_position: Vector3, spawn_yaw_degrees: float = 0.0) -> void
func get_muzzle_position() -> Vector3
func get_aim_direction() -> Vector3
func get_ignore_body() -> Node

# Aberrant
func setup(aberrant_id: String, weakened: bool = false) -> void
func weaken(seconds: float = 8.0) -> void
func tame(player: Node) -> bool
func is_weakened() -> bool
func is_tamed() -> bool

# Boss
func setup(boss_id: String) -> void

# Interactable base
func get_prompt(player: Node) -> String
func interact(player: Node) -> void

# Map root
func setup(spawn_tag: String) -> void
```

## UI

```gdscript
# HUD
func show_notification(text: String) -> void
func set_prompt(text: String) -> void
func show_fade(show: bool) -> void
func open_menu(tab_index: int = 0) -> void
func close_menu() -> void
```

`Main` presents a title screen with New Game / Continue / Settings then calls `ZoneRouter.goto_zone("Subway_SafeHouse", "intro")`.
