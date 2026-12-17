extends Node

## Build asset manifest for Project Eclipse Alpha 1.0.
##
## This autoload is the single source of truth for wired asset slots. Every
## texture, model scene, audio cue and generated bank path below is either
## statically preloaded (so Godot's exporter keeps it) or explicitly included
## by export_presets.cfg and read through AssetPackLoader at runtime.
##
## Maps call instantiate_zone_assets()/surfaces_for_zone() from MapBase so all
## four zones actively consume the manifest. Missing files are never assumed:
## callers fall back to procedural materials and synthesized audio.

const TIERS: Array[String] = ["low", "medium", "high"]
const ZONES: Array[String] = [
	"Subway_SafeHouse",
	"Ashfall_Outskirts",
	"District_1_Ruins",
	"Lab_Checkpoint_Arena",
]
const SURFACES: Array[String] = [
	"concrete", "wet_asphalt", "metal_grate",
	"wood_floor", "dirt_rubble", "water_puddle",
]

# --- Statically referenced albedo textures (exported by preload) -------------
const TEXTURE_SLOTS: Dictionary = {
	"low": {
		"concrete": preload("res://assets/textures/low/concrete_albedo.svg"),
		"wet_asphalt": preload("res://assets/textures/low/wet_asphalt_albedo.svg"),
		"metal_grate": preload("res://assets/textures/low/metal_grate_albedo.svg"),
		"wood_floor": preload("res://assets/textures/low/wood_floor_albedo.svg"),
		"dirt_rubble": preload("res://assets/textures/low/dirt_rubble_albedo.svg"),
		"water_puddle": preload("res://assets/textures/low/water_puddle_albedo.svg"),
	},
	"medium": {
		"concrete": preload("res://assets/textures/medium/concrete_albedo.svg"),
		"wet_asphalt": preload("res://assets/textures/medium/wet_asphalt_albedo.svg"),
		"metal_grate": preload("res://assets/textures/medium/metal_grate_albedo.svg"),
		"wood_floor": preload("res://assets/textures/medium/wood_floor_albedo.svg"),
		"dirt_rubble": preload("res://assets/textures/medium/dirt_rubble_albedo.svg"),
		"water_puddle": preload("res://assets/textures/medium/water_puddle_albedo.svg"),
	},
	"high": {
		"concrete": preload("res://assets/textures/high/concrete_albedo.svg"),
		"wet_asphalt": preload("res://assets/textures/high/wet_asphalt_albedo.svg"),
		"metal_grate": preload("res://assets/textures/high/metal_grate_albedo.svg"),
		"wood_floor": preload("res://assets/textures/high/wood_floor_albedo.svg"),
		"dirt_rubble": preload("res://assets/textures/high/dirt_rubble_albedo.svg"),
		"water_puddle": preload("res://assets/textures/high/water_puddle_albedo.svg"),
	},
}

const NORMAL_SLOTS: Dictionary = {
	"medium": {
		"concrete": preload("res://assets/textures/medium/concrete_normal.svg"),
		"wet_asphalt": preload("res://assets/textures/medium/wet_asphalt_normal.svg"),
		"metal_grate": preload("res://assets/textures/medium/metal_grate_normal.svg"),
		"wood_floor": preload("res://assets/textures/medium/wood_floor_normal.svg"),
		"dirt_rubble": preload("res://assets/textures/medium/dirt_rubble_normal.svg"),
		"water_puddle": preload("res://assets/textures/medium/water_puddle_normal.svg"),
	},
	"high": {
		"concrete": preload("res://assets/textures/high/concrete_normal.svg"),
		"wet_asphalt": preload("res://assets/textures/high/wet_asphalt_normal.svg"),
		"metal_grate": preload("res://assets/textures/high/metal_grate_normal.svg"),
		"wood_floor": preload("res://assets/textures/high/wood_floor_normal.svg"),
		"dirt_rubble": preload("res://assets/textures/high/dirt_rubble_normal.svg"),
		"water_puddle": preload("res://assets/textures/high/water_puddle_normal.svg"),
	},
}

const AO_SLOTS: Dictionary = {
	"high": {
		"concrete": preload("res://assets/textures/high/concrete_ao.svg"),
		"wet_asphalt": preload("res://assets/textures/high/wet_asphalt_ao.svg"),
		"metal_grate": preload("res://assets/textures/high/metal_grate_ao.svg"),
		"wood_floor": preload("res://assets/textures/high/wood_floor_ao.svg"),
		"dirt_rubble": preload("res://assets/textures/high/dirt_rubble_ao.svg"),
		"water_puddle": preload("res://assets/textures/high/water_puddle_ao.svg"),
	},
}

# --- Statically referenced model scenes (one wired 3D slot per zone) --------
const ZONE_SCENE_SLOTS: Dictionary = {
	"Subway_SafeHouse": preload("res://assets/models/environment/subway_probe.tscn"),
	"Ashfall_Outskirts": preload("res://assets/models/environment/ashfall_probe.tscn"),
	"District_1_Ruins": preload("res://assets/models/environment/district_probe.tscn"),
	"Lab_Checkpoint_Arena": preload("res://assets/models/environment/arena_probe.tscn"),
}

# --- Statically referenced audio (ambience/voice slots) --------------------
const AUDIO_STREAM_SLOTS: Dictionary = {
	"amb_subway": preload("res://assets/audio/ambience/amb_subway.wav"),
	"amb_outskirts": preload("res://assets/audio/ambience/amb_outskirts.wav"),
	"amb_district": preload("res://assets/audio/ambience/amb_district.wav"),
	"amb_arena": preload("res://assets/audio/ambience/amb_arena.wav"),
	"voice_opening": preload("res://assets/audio/voice/voice_opening.wav"),
	"voice_malakor": preload("res://assets/audio/voice/voice_malakor.wav"),
	"voice_serum": preload("res://assets/audio/voice/voice_serum.wav"),
}

# --- Generated banks (raw bytes; included by export filters) ---------------
const BANK_PATHS: Array[String] = [
	"res://assets/packs/textures_low.bank",
	"res://assets/packs/textures_medium.bank",
	"res://assets/packs/textures_high.bank",
	"res://assets/packs/audio_subway.bank",
	"res://assets/packs/audio_outskirts.bank",
	"res://assets/packs/audio_district.bank",
	"res://assets/packs/audio_arena.bank",
	"res://assets/packs/voice_and_ui.bank",
]

const ZONE_SURFACES: Dictionary = {
	"Subway_SafeHouse": ["concrete", "metal_grate", "wood_floor", "water_puddle"],
	"Ashfall_Outskirts": ["wet_asphalt", "concrete", "dirt_rubble", "water_puddle", "metal_grate"],
	"District_1_Ruins": ["concrete", "wet_asphalt", "dirt_rubble", "metal_grate"],
	"Lab_Checkpoint_Arena": ["metal_grate", "concrete", "water_puddle"],
}

const ZONE_DETAIL_POSITIONS: Dictionary = {
	"Subway_SafeHouse": Vector3(5.2, 0.3, 18.0),
	"Ashfall_Outskirts": Vector3(-14.5, 0.3, 12.0),
	"District_1_Ruins": Vector3(22.0, 0.3, 12.0),
	"Lab_Checkpoint_Arena": Vector3(-24.0, 0.3, -18.0),
}

const AUDIO_PACK_BY_ZONE: Dictionary = {
	"Subway_SafeHouse": "res://assets/packs/audio_subway.bank",
	"Ashfall_Outskirts": "res://assets/packs/audio_outskirts.bank",
	"District_1_Ruins": "res://assets/packs/audio_district.bank",
	"Lab_Checkpoint_Arena": "res://assets/packs/audio_arena.bank",
}

func _ready() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_signal("settings_changed") and not bus.is_connected("settings_changed", Callable(self, "_on_settings_changed")):
		bus.connect("settings_changed", Callable(self, "_on_settings_changed"))


func _on_settings_changed() -> void:
	# Texture tier changes are applied by MaterialPresetBank; this hook keeps
	# the manifest's cached state honest after graphics settings changes.
	pass


func tier_name(index: int) -> String:
	if index >= 0 and index < TIERS.size():
		return String(TIERS[index])
	return "medium"


func current_tier() -> String:
	var manager: Node = get_node_or_null("/root/GraphicsSettingsManager")
	if manager != null and manager.get("current_preset") != null:
		return tier_name(int(manager.get("current_preset")))
	return "medium"


func surfaces_for_zone(zone_id: String) -> Array:
	var value: Variant = ZONE_SURFACES.get(zone_id, null)
	if value is Array:
		return value as Array
	return SURFACES.duplicate()


func get_texture(surface: String, tier: String = "", _zone_id: String = "") -> Texture2D:
	var tier_key: String = tier if tier != "" else current_tier()
	var tier_map: Variant = TEXTURE_SLOTS.get(tier_key, null)
	if tier_map is Dictionary:
		var resource: Variant = (tier_map as Dictionary).get(surface, null)
		if resource is Texture2D:
			return resource as Texture2D
	# Low fallback keeps procedural-only projects valid.
	var low_map: Dictionary = TEXTURE_SLOTS.get("low", {})
	var fallback: Variant = low_map.get(surface, null)
	if fallback is Texture2D:
		return fallback as Texture2D
	return null


func get_normal_texture(surface: String, tier: String = "") -> Texture2D:
	var tier_key: String = tier if tier != "" else current_tier()
	var tier_map: Variant = NORMAL_SLOTS.get(tier_key, null)
	if tier_map is Dictionary:
		var resource: Variant = (tier_map as Dictionary).get(surface, null)
		if resource is Texture2D:
			return resource as Texture2D
	return null


func get_ao_texture(surface: String, tier: String = "") -> Texture2D:
	var tier_key: String = tier if tier != "" else current_tier()
	var tier_map: Variant = AO_SLOTS.get(tier_key, null)
	if tier_map is Dictionary:
		var resource: Variant = (tier_map as Dictionary).get(surface, null)
		if resource is Texture2D:
			return resource as Texture2D
	return null


func get_audio_stream(cue_id: String) -> AudioStream:
	var resource: Variant = AUDIO_STREAM_SLOTS.get(cue_id, null)
	if resource is AudioStream:
		return resource as AudioStream
	return null


func get_zone_scene(zone_id: String) -> PackedScene:
	var resource: Variant = ZONE_SCENE_SLOTS.get(zone_id, null)
	if resource is PackedScene:
		return resource as PackedScene
	return null


func get_audio_pack_for_zone(zone_id: String) -> String:
	return String(AUDIO_PACK_BY_ZONE.get(zone_id, ""))


func get_bank_paths(tier: String = "", kind: String = "") -> Array:
	var loader: Node = get_node_or_null("/root/AssetPackLoader")
	if loader != null and loader.has_method("get_packs"):
		var configured: Array = loader.call("get_packs", tier, kind)
		if not configured.is_empty():
			var paths: Array = []
			for entry in configured:
				if entry is Dictionary:
					paths.append(String((entry as Dictionary).get("path", "")))
			return paths
	var paths: Array = []
	for path in BANK_PATHS:
		paths.append(String(path))
	return paths


func instantiate_zone_assets(zone_id: String, parent: Node) -> Node:
	var packed: PackedScene = get_zone_scene(zone_id)
	if packed == null or parent == null:
		return null
	var instance: Node = packed.instantiate()
	if instance == null:
		return null
	instance.name = "WiredAssetSlot_%s" % zone_id
	var position: Variant = ZONE_DETAIL_POSITIONS.get(zone_id, Vector3.ZERO)
	if instance is Node3D and position is Vector3:
		(instance as Node3D).position = position as Vector3
	instance.set_meta("asset_manifest_zone", zone_id)
	instance.set_meta("asset_manifest_tier", current_tier())
	parent.add_child(instance)
	return instance


func report() -> Dictionary:
	var loader: Node = get_node_or_null("/root/AssetPackLoader")
	var pack_report: Dictionary = {}
	if loader != null and loader.has_method("report"):
		pack_report = loader.call("report")
	return {
		"tier": current_tier(),
		"zones": ZONES.duplicate(),
		"surfaces": SURFACES.duplicate(),
		"texture_variants": TEXTURE_SLOTS.size(),
		"model_slots": ZONE_SCENE_SLOTS.size(),
		"audio_stream_slots": AUDIO_STREAM_SLOTS.size(),
		"packs": pack_report,
	}
