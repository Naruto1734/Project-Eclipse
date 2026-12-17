extends Node
## Stable cue table for Project Eclipse.
## Every entry lists optional import slots under res://assets/audio/<family>/.
## AudioManager checks those slots and synthesizes a fallback when absent.

const BUS_SFX: String = "SFX"
const BUS_AMBIENCE: String = "Ambience"
const BUS_MUSIC: String = "Music"
const BUS_VOICE: String = "Voice"

const SURFACES: Array = [
    "concrete", "wet_asphalt", "metal_grate",
    "wood_floor", "dirt_rubble", "water_puddle",
]
const GAITS: Array = ["walk", "sprint", "crouch"]
const VARIATIONS_PER_CUE: int = 6
const AUDIO_PACK_SLOTS: Dictionary = {
	"Subway_SafeHouse": "res://assets/packs/audio_subway.bank",
	"Ashfall_Outskirts": "res://assets/packs/audio_outskirts.bank",
	"District_1_Ruins": "res://assets/packs/audio_district.bank",
	"Lab_Checkpoint_Arena": "res://assets/packs/audio_arena.bank",
	"voice_ui": "res://assets/packs/voice_and_ui.bank",
}
const FOOTSTEP_CUES: Array = [
    "footstep_concrete_walk", "footstep_concrete_sprint", "footstep_concrete_crouch",
    "footstep_wet_asphalt_walk", "footstep_wet_asphalt_sprint", "footstep_wet_asphalt_crouch",
    "footstep_metal_grate_walk", "footstep_metal_grate_sprint", "footstep_metal_grate_crouch",
    "footstep_wood_floor_walk", "footstep_wood_floor_sprint", "footstep_wood_floor_crouch",
    "footstep_dirt_rubble_walk", "footstep_dirt_rubble_sprint", "footstep_dirt_rubble_crouch",
    "footstep_water_puddle_walk", "footstep_water_puddle_sprint", "footstep_water_puddle_crouch",
]

const AMBIENCE_BY_ZONE: Dictionary = {
    "Subway_SafeHouse": "amb_subway",
    "Ashfall_Outskirts": "amb_outskirts",
    "District_1_Ruins": "amb_district",
    "Lab_Checkpoint_Arena": "amb_arena",
}
const MUSIC_BY_ZONE: Dictionary = {
    "Subway_SafeHouse": "music_safehouse",
    "Ashfall_Outskirts": "music_exploration",
    "District_1_Ruins": "music_exploration",
    "Lab_Checkpoint_Arena": "music_boss",
}

var DATABASE: Dictionary = {}


func _ready() -> void:
    _ensure_built()


func _ensure_built() -> void:
    if DATABASE.is_empty():
        _build_database()


func _build_database() -> void:
    DATABASE.clear()
    _build_footsteps()
    _build_movement()
    _build_interactions()
    _build_combat()
    _build_status()
    _build_monsters()
    _build_bosses()
    _build_ui()
    _build_ambience_music()
    _build_voice()


# ---------------------------------------------------------------------------
# Public API (docs/API_CONTRACT.md)
# ---------------------------------------------------------------------------

func has_cue(cue_id: String) -> bool:
    _ensure_built()
    return DATABASE.has(cue_id)


func get_entry(cue_id: String) -> Dictionary:
    _ensure_built()
    if DATABASE.has(cue_id):
        var copy: Variant = _deep_copy(DATABASE[cue_id])
        if copy is Dictionary:
            return copy as Dictionary
        return {}
    var empty: Dictionary = _deep_copy({
        "bus": "SFX",
        "volume_db": 0.0,
        "pitch_jitter": 0.0,
        "cooldown": 0.0,
        "max_voices": 0,
        "files": [],
        "synth": {},
        "missing": true,
    })
    empty["missing"] = true
    return empty


func get_all_cues() -> Array:
    _ensure_built()
    var ids: Array = []
    for key in DATABASE.keys():
        ids.append(String(key))
    ids.sort()
    return ids


func get_ambience_for_zone(zone_id: String) -> String:
    _ensure_built()
    if AMBIENCE_BY_ZONE.has(zone_id):
        return String(AMBIENCE_BY_ZONE[zone_id])
    return ""


func get_music_for_zone(zone_id: String) -> String:
    _ensure_built()
    if MUSIC_BY_ZONE.has(zone_id):
        return String(MUSIC_BY_ZONE[zone_id])
    return ""


func get_variation_paths(cue_id: String) -> Array:
    _ensure_built()
    if DATABASE.has(cue_id):
        var entry: Dictionary = DATABASE[cue_id]
        var files: Variant = entry.get("files", [])
        if files is Array:
            return (files as Array).duplicate()
    return []


func get_variation_path(cue_id: String, index: int) -> String:
    var paths: Array = get_variation_paths(cue_id)
    if paths.is_empty():
        return ""
    var safe_index: int = wrapi(index, 0, paths.size())
    return String(paths[safe_index])


func get_audio_pack_for_zone(zone_id: String) -> String:
    return String(AUDIO_PACK_SLOTS.get(zone_id, ""))


func get_audio_pack_slots(zone_id: String = "") -> Array:
    if zone_id != "" and AUDIO_PACK_SLOTS.has(zone_id):
        return [String(AUDIO_PACK_SLOTS[zone_id])]
    var paths: Array = []
    for key in AUDIO_PACK_SLOTS.keys():
        paths.append(String(AUDIO_PACK_SLOTS[key]))
    return paths


# ---------------------------------------------------------------------------
# Builders
# ---------------------------------------------------------------------------

func _deep_copy(value: Variant) -> Variant:
    if value is Dictionary:
        var result: Dictionary = {}
        for key in (value as Dictionary).keys():
            result[key] = _deep_copy((value as Dictionary)[key])
        return result
    if value is Array:
        var result_array: Array = []
        for item in (value as Array):
            result_array.append(_deep_copy(item))
        return result_array
    return value


func _file_slots(family: String, cue_id: String) -> Array:
    # Six deterministic variation slots per cue. Slot 01 is the un-suffixed
    # base file; slots 02..06 use _02.._06 suffixes in both formats.
    var slots: Array = []
    for index in range(1, VARIATIONS_PER_CUE + 1):
        var suffix: String = "" if index == 1 else "_%02d" % index
        slots.append("res://assets/audio/%s/%s%s.ogg" % [family, cue_id, suffix])
        slots.append("res://assets/audio/%s/%s%s.wav" % [family, cue_id, suffix])
    return slots


func _add(cue_id: String, bus: String, family: String, spec: Dictionary) -> void:
    var synth: Dictionary = {}
    var custom: Variant = spec.get("synth", null)
    if custom is Dictionary:
        for key in (custom as Dictionary).keys():
            synth[key] = (custom as Dictionary)[key]
    var duration: float = float(synth.get("duration", 0.2))
    if not synth.has("duration"):
        synth["duration"] = duration
    if not synth.has("freq"):
        synth["freq"] = 220.0
    if not synth.has("waveform"):
        synth["waveform"] = "sine"
    if not synth.has("noise"):
        synth["noise"] = 0.0
    if not synth.has("attack"):
        synth["attack"] = minf(0.012, duration * 0.06)
    if not synth.has("decay"):
        synth["decay"] = duration * 0.24
    if not synth.has("sustain"):
        synth["sustain"] = 0.22 if duration < 1.0 else 0.65
    if not synth.has("release"):
        synth["release"] = duration * 0.55
    if not synth.has("sweep_to"):
        synth["sweep_to"] = 0.0
    if not synth.has("loop"):
        synth["loop"] = false
    DATABASE[cue_id] = {
        "bus": bus,
        "volume_db": float(spec.get("volume_db", 0.0)),
        "pitch_jitter": float(spec.get("pitch_jitter", 0.035)),
        "cooldown": maxf(0.0, float(spec.get("cooldown", 0.05))),
        "max_voices": maxi(1, int(spec.get("max_voices", 4))),
        "files": _file_slots(family, cue_id),
        "variations": VARIATIONS_PER_CUE,
        "synth": synth,
    }


func _add_batch(family: String, bus: String, specs: Dictionary) -> void:
    for key in specs.keys():
        var spec: Variant = specs[key]
        if spec is Dictionary:
            _add(String(key), bus, family, spec)


func _build_footsteps() -> void:
    # Each surface/gait pair gets its own pitch, length, noise and cadence.
    var surfaces: Dictionary = {
        "concrete": {"freq": 150.0, "duration": 0.115, "noise": 0.55, "waveform": "impact", "sweep": 55.0, "gain": 0.0},
        "wet_asphalt": {"freq": 118.0, "duration": 0.150, "noise": 0.72, "waveform": "noise", "sweep": 44.0, "gain": -1.0},
        "metal_grate": {"freq": 430.0, "duration": 0.175, "noise": 0.42, "waveform": "harmonic", "sweep": 250.0, "gain": -2.0},
        "wood_floor": {"freq": 215.0, "duration": 0.130, "noise": 0.38, "waveform": "impact", "sweep": 92.0, "gain": -1.5},
        "dirt_rubble": {"freq": 92.0, "duration": 0.165, "noise": 0.82, "waveform": "noise", "sweep": 34.0, "gain": -2.0},
        "water_puddle": {"freq": 285.0, "duration": 0.210, "noise": 0.66, "waveform": "noise", "sweep": 910.0, "gain": -3.0},
    }
    var gaits: Dictionary = {
        "walk": {"pitch": 1.00, "time": 1.00, "gain": -2.0, "cooldown": 0.08, "voices": 3},
        "sprint": {"pitch": 1.22, "time": 0.80, "gain": 1.0, "cooldown": 0.08, "voices": 4},
        "crouch": {"pitch": 0.68, "time": 1.40, "gain": -7.0, "cooldown": 0.11, "voices": 2},
    }
    for cue_variant in FOOTSTEP_CUES:
        var cue_id: String = String(cue_variant)
        var parts: PackedStringArray = cue_id.split("_")
        var gait: String = parts[parts.size() - 1]
        var surface: String = cue_id.substr(9, cue_id.length() - 9 - gait.length() - 1)
        var s_index: int = SURFACES.find(surface)
        var g_index: int = GAITS.find(gait)
        if s_index < 0 or g_index < 0:
            continue
        var surface_cfg: Dictionary = surfaces[surface]
        var gait_cfg: Dictionary = gaits[gait]
        var freq: float = float(surface_cfg["freq"]) * float(gait_cfg["pitch"]) * (1.0 + 0.021 * float(s_index))
        var duration: float = float(surface_cfg["duration"]) * float(gait_cfg["time"]) * (1.0 + 0.017 * float(g_index))
        var noise: float = clampf(float(surface_cfg["noise"]) + 0.025 * float(g_index), 0.0, 1.0)
        _add(cue_id, BUS_SFX, "movement", {
            "volume_db": float(surface_cfg["gain"]) + float(gait_cfg["gain"]),
            "pitch_jitter": 0.055,
            "cooldown": float(gait_cfg["cooldown"]),
            "max_voices": int(gait_cfg["voices"]),
            "synth": {
                "duration": duration,
                "freq": freq,
                "waveform": String(surface_cfg["waveform"]),
                "noise": noise,
                "attack": 0.002,
                "decay": duration * 0.32,
                "sustain": 0.05,
                "release": duration * 0.58,
                "sweep_to": float(surface_cfg["sweep"]) * float(gait_cfg["pitch"]),
                "loop": false,
            },
        })

func _build_movement() -> void:
    _add_batch("movement", BUS_SFX, {
        "dodge_cloth": {"volume_db": -4.0, "pitch_jitter": 0.06, "cooldown": 0.12, "max_voices": 3,
            "synth": {"duration": 0.24, "freq": 620.0, "waveform": "noise", "noise": 0.85, "sweep_to": 180.0}},
        "dodge_impact": {"cooldown": 0.12, "max_voices": 3,
            "synth": {"duration": 0.16, "freq": 105.0, "waveform": "impact", "noise": 0.5, "sweep_to": 45.0,
                "tail": {"delay": 0.05, "duration": 0.06, "freq": 900.0, "noise": 0.7, "level": 0.22}}},
        "jump_takeoff": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.18, "freq": 180.0, "waveform": "impact", "noise": 0.5, "sweep_to": 300.0}},
        "jump_land": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.22, "freq": 90.0, "waveform": "impact", "noise": 0.62, "sweep_to": 40.0}},
        "stamina_pant": {"volume_db": -6.0, "pitch_jitter": 0.08, "cooldown": 0.55, "max_voices": 2,
            "synth": {"duration": 0.42, "freq": 320.0, "waveform": "noise", "noise": 0.8, "sweep_to": 140.0}},
        "serum_pulse": {"volume_db": -8.0, "pitch_jitter": 0.02, "cooldown": 0.9, "max_voices": 1,
            "synth": {"duration": 0.9, "freq": 70.0, "waveform": "harmonic", "noise": 0.08, "sweep_to": 105.0}},
    })


func _build_interactions() -> void:
    _add_batch("interactions", BUS_SFX, {
        "locker_creak": {"cooldown": 0.4, "max_voices": 2,
            "synth": {"duration": 0.55, "freq": 240.0, "waveform": "saw", "noise": 0.25, "sweep_to": 90.0}},
        "locker_latch": {"cooldown": 0.1, "max_voices": 3,
            "synth": {"duration": 0.11, "freq": 950.0, "waveform": "impact", "noise": 0.35, "sweep_to": 420.0,
                "tail": {"delay": 0.03, "duration": 0.05, "freq": 1400.0, "noise": 0.8, "level": 0.3}}},
        "door_groan": {"cooldown": 0.6, "max_voices": 2,
            "synth": {"duration": 0.8, "freq": 95.0, "waveform": "saw", "noise": 0.3, "sweep_to": 55.0}},
        "door_slam": {"cooldown": 0.3, "max_voices": 3,
            "synth": {"duration": 0.35, "freq": 70.0, "waveform": "impact", "noise": 0.65, "sweep_to": 30.0,
                "tail": {"delay": 0.08, "duration": 0.2, "freq": 210.0, "noise": 0.85, "level": 0.4}}},
        "chest_wood_pop": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.13, "freq": 330.0, "waveform": "impact", "noise": 0.3, "sweep_to": 120.0}},
        "chest_metal_pop": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.16, "freq": 760.0, "waveform": "harmonic", "noise": 0.35, "sweep_to": 300.0,
                "tail": {"delay": 0.05, "duration": 0.09, "freq": 1200.0, "noise": 0.6, "level": 0.28}}},
        "pickup_ammo": {"cooldown": 0.07, "max_voices": 4,
            "synth": {"duration": 0.12, "freq": 1250.0, "waveform": "sine", "noise": 0.15, "sweep_to": 900.0}},
        "pickup_medkit": {"cooldown": 0.07, "max_voices": 4,
            "synth": {"duration": 0.16, "freq": 880.0, "waveform": "harmonic", "noise": 0.12, "sweep_to": 1320.0}},
        "pickup_drink": {"cooldown": 0.07, "max_voices": 4,
            "synth": {"duration": 0.14, "freq": 1050.0, "waveform": "sine", "noise": 0.2, "sweep_to": 700.0}},
        "keycard_unlock": {"cooldown": 0.3, "max_voices": 2,
            "synth": {"duration": 0.42, "freq": 520.0, "waveform": "harmonic", "noise": 0.1, "sweep_to": 1040.0}},
        "gate_unlock": {"cooldown": 0.8, "max_voices": 2,
            "synth": {"duration": 0.75, "freq": 130.0, "waveform": "saw", "noise": 0.25, "sweep_to": 60.0,
                "tail": {"delay": 0.25, "duration": 0.3, "freq": 480.0, "noise": 0.6, "level": 0.3}}},
        "zone_transition": {"volume_db": -3.0, "cooldown": 1.2, "max_voices": 2,
            "synth": {"duration": 1.1, "freq": 180.0, "waveform": "noise", "noise": 0.7, "sweep_to": 40.0}},
    })

func _build_combat() -> void:
    # Gun cues pair a short transient body with a distinct mechanical tail.
    _add_batch("combat", BUS_SFX, {
        "gun_pistol_fire": {"volume_db": -1.0, "pitch_jitter": 0.05, "cooldown": 0.05, "max_voices": 6,
            "synth": {"duration": 0.16, "freq": 190.0, "waveform": "impact", "noise": 0.75, "sweep_to": 55.0,
                "tail": {"delay": 0.055, "duration": 0.09, "freq": 1500.0, "noise": 0.9, "level": 0.32}}},
        "gun_smg_fire": {"volume_db": -2.5, "pitch_jitter": 0.06, "cooldown": 0.04, "max_voices": 6,
            "synth": {"duration": 0.11, "freq": 240.0, "waveform": "impact", "noise": 0.72, "sweep_to": 70.0,
                "tail": {"delay": 0.035, "duration": 0.06, "freq": 1900.0, "noise": 0.9, "level": 0.25}}},
        "gun_shotgun_fire": {"volume_db": 1.0, "pitch_jitter": 0.04, "cooldown": 0.2, "max_voices": 4,
            "synth": {"duration": 0.34, "freq": 105.0, "waveform": "impact", "noise": 0.85, "sweep_to": 28.0,
                "tail": {"delay": 0.1, "duration": 0.18, "freq": 700.0, "noise": 0.85, "level": 0.4}}},
        "gun_ar_fire": {"volume_db": -1.5, "pitch_jitter": 0.055, "cooldown": 0.05, "max_voices": 6,
            "synth": {"duration": 0.14, "freq": 210.0, "waveform": "impact", "noise": 0.78, "sweep_to": 60.0,
                "tail": {"delay": 0.045, "duration": 0.08, "freq": 1700.0, "noise": 0.9, "level": 0.3}}},
        "gun_sniper_fire": {"volume_db": 2.0, "pitch_jitter": 0.03, "cooldown": 0.35, "max_voices": 3,
            "synth": {"duration": 0.42, "freq": 130.0, "waveform": "impact", "noise": 0.7, "sweep_to": 35.0,
                "tail": {"delay": 0.12, "duration": 0.22, "freq": 900.0, "noise": 0.8, "level": 0.35}}},
        "gun_dry_click": {"volume_db": -5.0, "pitch_jitter": 0.04, "cooldown": 0.08, "max_voices": 4,
            "synth": {"duration": 0.06, "freq": 1600.0, "waveform": "square", "noise": 0.5, "sweep_to": 700.0,
                "tail": {"delay": 0.02, "duration": 0.03, "freq": 2100.0, "noise": 0.8, "level": 0.18}}},
        "reload_mag_release": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.14, "freq": 720.0, "waveform": "impact", "noise": 0.45, "sweep_to": 380.0,
                "tail": {"delay": 0.04, "duration": 0.07, "freq": 1100.0, "noise": 0.7, "level": 0.25}}},
        "reload_slide_rack": {"cooldown": 0.25, "max_voices": 3,
            "synth": {"duration": 0.28, "freq": 480.0, "waveform": "saw", "noise": 0.5, "sweep_to": 950.0,
                "tail": {"delay": 0.1, "duration": 0.13, "freq": 1750.0, "noise": 0.85, "level": 0.3}}},
        "bullet_whiz": {"cooldown": 0.06, "max_voices": 4,
            "synth": {"duration": 0.3, "freq": 1400.0, "waveform": "sine", "noise": 0.25, "sweep_to": 380.0}},
        "ricochet_metal": {"cooldown": 0.12, "max_voices": 4,
            "synth": {"duration": 0.4, "freq": 1800.0, "waveform": "harmonic", "noise": 0.3, "sweep_to": 500.0}},
        "ricochet_concrete": {"cooldown": 0.12, "max_voices": 4,
            "synth": {"duration": 0.24, "freq": 520.0, "waveform": "noise", "noise": 0.7, "sweep_to": 180.0}},
        "hit_flesh": {"cooldown": 0.07, "max_voices": 5,
            "synth": {"duration": 0.19, "freq": 130.0, "waveform": "impact", "noise": 0.7, "sweep_to": 55.0}},
        "hit_chitin": {"cooldown": 0.07, "max_voices": 5,
            "synth": {"duration": 0.2, "freq": 900.0, "waveform": "square", "noise": 0.5, "sweep_to": 260.0,
                "tail": {"delay": 0.05, "duration": 0.08, "freq": 1300.0, "noise": 0.7, "level": 0.25}}},
        "hit_headshot": {"cooldown": 0.12, "max_voices": 4,
            "synth": {"duration": 0.3, "freq": 1050.0, "waveform": "harmonic", "noise": 0.35, "sweep_to": 340.0}},
        "hit_weakpoint": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.35, "freq": 1400.0, "waveform": "harmonic", "noise": 0.25, "sweep_to": 2100.0}},
        "tamer_dart": {"cooldown": 0.1, "max_voices": 4,
            "synth": {"duration": 0.18, "freq": 760.0, "waveform": "sine", "noise": 0.25, "sweep_to": 1250.0,
                "tail": {"delay": 0.05, "duration": 0.07, "freq": 1650.0, "noise": 0.6, "level": 0.22}}},
        "tamer_lock": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.3, "freq": 300.0, "waveform": "harmonic", "noise": 0.15, "sweep_to": 620.0}},
        # Per-weapon staged reload variations. Each has six import slots.
        "reload_pistol_mag": {"volume_db": -2.0, "cooldown": 0.25, "max_voices": 3,
            "synth": {"duration": 0.42, "freq": 660.0, "waveform": "impact", "noise": 0.4, "sweep_to": 310.0,
                "tail": {"delay": 0.14, "duration": 0.12, "freq": 1350.0, "noise": 0.7, "level": 0.24}}},
        "reload_smg_mag": {"volume_db": -2.5, "cooldown": 0.22, "max_voices": 3,
            "synth": {"duration": 0.36, "freq": 780.0, "waveform": "impact", "noise": 0.44, "sweep_to": 360.0}},
        "reload_shotgun_shells": {"volume_db": -1.0, "cooldown": 0.35, "max_voices": 3,
            "synth": {"duration": 0.62, "freq": 520.0, "waveform": "impact", "noise": 0.55, "sweep_to": 190.0,
                "tail": {"delay": 0.22, "duration": 0.2, "freq": 900.0, "noise": 0.75, "level": 0.28}}},
        "reload_ar_mag": {"volume_db": -2.0, "cooldown": 0.26, "max_voices": 3,
            "synth": {"duration": 0.44, "freq": 700.0, "waveform": "impact", "noise": 0.46, "sweep_to": 330.0}},
        "reload_sniper_bolt": {"volume_db": -1.5, "cooldown": 0.4, "max_voices": 3,
            "synth": {"duration": 0.58, "freq": 420.0, "waveform": "saw", "noise": 0.35, "sweep_to": 980.0}},
        "weapon_jam_clear": {"volume_db": -2.0, "cooldown": 0.7, "max_voices": 2,
            "synth": {"duration": 0.55, "freq": 380.0, "waveform": "square", "noise": 0.42, "sweep_to": 900.0}},
    })

func _build_status() -> void:
    _add_batch("status", BUS_SFX, {
        "bandage_rip": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.3, "freq": 1500.0, "waveform": "noise", "noise": 0.9, "sweep_to": 600.0}},
        "bandage_wrap": {"cooldown": 0.25, "max_voices": 3,
            "synth": {"duration": 0.36, "freq": 420.0, "waveform": "noise", "noise": 0.7, "sweep_to": 200.0}},
        "medkit_zip": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.22, "freq": 1800.0, "waveform": "saw", "noise": 0.55, "sweep_to": 700.0,
                "tail": {"delay": 0.06, "duration": 0.08, "freq": 2200.0, "noise": 0.8, "level": 0.22}}},
        "medkit_heal": {"cooldown": 0.5, "max_voices": 2,
            "synth": {"duration": 0.75, "freq": 440.0, "waveform": "harmonic", "noise": 0.08, "sweep_to": 880.0}},
        "drink_crack": {"cooldown": 0.12, "max_voices": 3,
            "synth": {"duration": 0.1, "freq": 1100.0, "waveform": "impact", "noise": 0.5, "sweep_to": 600.0}},
        "drink_gulp": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.32, "freq": 260.0, "waveform": "noise", "noise": 0.6, "sweep_to": 130.0}},
        "buff_activated": {"cooldown": 0.4, "max_voices": 3,
            "synth": {"duration": 0.6, "freq": 330.0, "waveform": "harmonic", "noise": 0.1, "sweep_to": 990.0}},
        "buff_expiring": {"cooldown": 0.4, "max_voices": 3,
            "synth": {"duration": 0.5, "freq": 520.0, "waveform": "sine", "noise": 0.1, "sweep_to": 180.0}},
        "low_hp_heartbeat": {"volume_db": -4.0, "pitch_jitter": 0.015, "cooldown": 0.7, "max_voices": 1,
            "synth": {"duration": 0.85, "freq": 62.0, "waveform": "sine", "noise": 0.05, "sweep_to": 44.0, "loop": true}},
        "damage_grunt": {"cooldown": 0.3, "max_voices": 3,
            "synth": {"duration": 0.45, "freq": 155.0, "waveform": "saw", "noise": 0.4, "sweep_to": 95.0}},
        "damage_impact": {"cooldown": 0.12, "max_voices": 4,
            "synth": {"duration": 0.28, "freq": 85.0, "waveform": "impact", "noise": 0.68, "sweep_to": 35.0}},
        "medkit_use": {"cooldown": 0.5, "max_voices": 2,
            "synth": {"duration": 0.8, "freq": 520.0, "waveform": "harmonic", "noise": 0.12, "sweep_to": 990.0}},
        "drink_use": {"cooldown": 0.35, "max_voices": 2,
            "synth": {"duration": 0.48, "freq": 340.0, "waveform": "noise", "noise": 0.62, "sweep_to": 150.0}},
        "medkit_heal_pulse": {"cooldown": 0.8, "max_voices": 2,
            "synth": {"duration": 1.1, "freq": 620.0, "waveform": "harmonic", "noise": 0.06, "sweep_to": 1240.0}},
    })


func _build_monsters() -> void:
    _add_batch("monsters", BUS_SFX, {
        "ashpup_skitter": {"cooldown": 0.1, "max_voices": 4,
            "synth": {"duration": 0.12, "freq": 1250.0, "waveform": "noise", "noise": 0.85, "sweep_to": 700.0}},
        "ashpup_breath": {"cooldown": 0.5, "max_voices": 2,
            "synth": {"duration": 0.5, "freq": 210.0, "waveform": "noise", "noise": 0.75, "sweep_to": 110.0}},
        "ashpup_growl": {"cooldown": 0.6, "max_voices": 2,
            "synth": {"duration": 0.6, "freq": 100.0, "waveform": "saw", "noise": 0.4, "sweep_to": 65.0}},
        "aberrant_skitter": {"cooldown": 0.09, "max_voices": 4,
            "synth": {"duration": 0.16, "freq": 1550.0, "waveform": "noise", "noise": 0.9, "sweep_to": 900.0}},
        "aberrant_growl": {"cooldown": 0.65, "max_voices": 2,
            "synth": {"duration": 0.7, "freq": 85.0, "waveform": "saw", "noise": 0.5, "sweep_to": 50.0}},
        "weakened_telegraph": {"cooldown": 0.4, "max_voices": 2,
            "synth": {"duration": 0.5, "freq": 300.0, "waveform": "sine", "noise": 0.15, "sweep_to": 120.0}},
        "stunned_telegraph": {"cooldown": 0.4, "max_voices": 2,
            "synth": {"duration": 0.42, "freq": 190.0, "waveform": "square", "noise": 0.35, "sweep_to": 80.0}},
        "collar_launch": {"cooldown": 0.15, "max_voices": 3,
            "synth": {"duration": 0.22, "freq": 820.0, "waveform": "sine", "noise": 0.2, "sweep_to": 1600.0,
                "tail": {"delay": 0.06, "duration": 0.08, "freq": 1900.0, "noise": 0.6, "level": 0.2}}},
        "collar_lock_hum": {"cooldown": 0.5, "max_voices": 2,
            "synth": {"duration": 0.7, "freq": 140.0, "waveform": "harmonic", "noise": 0.12, "sweep_to": 200.0}},
        "tame_success": {"cooldown": 0.6, "max_voices": 2,
            "synth": {"duration": 0.9, "freq": 520.0, "waveform": "harmonic", "noise": 0.08, "sweep_to": 1040.0}},
        "pet_happy_chirp": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.22, "freq": 1500.0, "waveform": "sine", "noise": 0.1, "sweep_to": 2300.0}},
        "pet_follow_ack": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.24, "freq": 700.0, "waveform": "sine", "noise": 0.1, "sweep_to": 950.0}},
        "pet_attack_ack": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.26, "freq": 480.0, "waveform": "saw", "noise": 0.3, "sweep_to": 720.0}},
        "pet_guard_ack": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.3, "freq": 390.0, "waveform": "harmonic", "noise": 0.12, "sweep_to": 520.0}},
        "pet_attack": {"cooldown": 0.1, "max_voices": 4,
            "synth": {"duration": 0.3, "freq": 260.0, "waveform": "impact", "noise": 0.6, "sweep_to": 90.0,
                "tail": {"delay": 0.06, "duration": 0.09, "freq": 1000.0, "noise": 0.7, "level": 0.25}}},
        "pet_hurt": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.35, "freq": 220.0, "waveform": "saw", "noise": 0.45, "sweep_to": 110.0}},
        "monster_weakened_pulse": {"volume_db": -5.0, "cooldown": 0.6, "max_voices": 2,
            "synth": {"duration": 0.7, "freq": 140.0, "waveform": "harmonic", "noise": 0.2, "sweep_to": 90.0}},
        "pet_command_cycle": {"cooldown": 0.2, "max_voices": 3,
            "synth": {"duration": 0.28, "freq": 860.0, "waveform": "sine", "noise": 0.1, "sweep_to": 1180.0}},
        "collar_lock_ready": {"cooldown": 0.4, "max_voices": 2,
            "synth": {"duration": 0.5, "freq": 240.0, "waveform": "harmonic", "noise": 0.14, "sweep_to": 480.0}},
        "aberrant_pained_yelp": {"cooldown": 0.45, "max_voices": 3,
            "synth": {"duration": 0.5, "freq": 320.0, "waveform": "saw", "noise": 0.4, "sweep_to": 140.0}},
    })

func _build_bosses() -> void:
    _add_batch("bosses", BUS_SFX, {
        "boss_footfall": {"cooldown": 0.7, "max_voices": 2,
            "synth": {"duration": 0.55, "freq": 55.0, "waveform": "impact", "noise": 0.7, "sweep_to": 25.0}},
        "boss_ground_shake": {"cooldown": 1.5, "max_voices": 1,
            "synth": {"duration": 1.2, "freq": 38.0, "waveform": "sine", "noise": 0.2, "sweep_to": 22.0}},
        "boss_roar": {"cooldown": 2.0, "max_voices": 1,
            "synth": {"duration": 1.4, "freq": 80.0, "waveform": "saw", "noise": 0.5, "sweep_to": 45.0}},
        "boss_charge_windup": {"cooldown": 1.2, "max_voices": 2,
            "synth": {"duration": 1.0, "freq": 120.0, "waveform": "saw", "noise": 0.3, "sweep_to": 420.0}},
        "boss_form2_mutate": {"cooldown": 2.5, "max_voices": 1,
            "synth": {"duration": 1.6, "freq": 65.0, "waveform": "noise", "noise": 0.75, "sweep_to": 30.0}},
        "boss_form3_awaken": {"cooldown": 3.0, "max_voices": 1,
            "synth": {"duration": 2.0, "freq": 48.0, "waveform": "harmonic", "noise": 0.4, "sweep_to": 120.0}},
        "boss_defeat": {"cooldown": 3.0, "max_voices": 1,
            "synth": {"duration": 2.2, "freq": 90.0, "waveform": "harmonic", "noise": 0.25, "sweep_to": 40.0}},
        "boss_loot_fanfare": {"cooldown": 2.0, "max_voices": 1,
            "synth": {"duration": 1.5, "freq": 440.0, "waveform": "harmonic", "noise": 0.08, "sweep_to": 1320.0}},
        "boss_form1_charge": {"cooldown": 1.2, "max_voices": 2,
            "synth": {"duration": 0.9, "freq": 110.0, "waveform": "saw", "noise": 0.3, "sweep_to": 380.0}},
        "boss_form2_tear": {"cooldown": 2.0, "max_voices": 1,
            "synth": {"duration": 1.3, "freq": 70.0, "waveform": "noise", "noise": 0.78, "sweep_to": 32.0}},
        "boss_form3_rift_surge": {"cooldown": 2.5, "max_voices": 1,
            "synth": {"duration": 1.8, "freq": 52.0, "waveform": "harmonic", "noise": 0.48, "sweep_to": 140.0}},
        "boss_phase_transition": {"cooldown": 3.0, "max_voices": 1,
            "synth": {"duration": 2.4, "freq": 60.0, "waveform": "harmonic", "noise": 0.35, "sweep_to": 180.0}},
    })


func _build_ui() -> void:
    _add_batch("ui", BUS_SFX, {
        "ui_hover": {"volume_db": -10.0, "pitch_jitter": 0.02, "cooldown": 0.02, "max_voices": 6,
            "synth": {"duration": 0.06, "freq": 1800.0, "waveform": "sine", "noise": 0.05, "sweep_to": 1500.0}},
        "ui_tap": {"volume_db": -5.0, "pitch_jitter": 0.03, "cooldown": 0.02, "max_voices": 6,
            "synth": {"duration": 0.09, "freq": 1200.0, "waveform": "sine", "noise": 0.1, "sweep_to": 800.0}},
        "ui_skill_allocate": {"cooldown": 0.06, "max_voices": 4,
            "synth": {"duration": 0.45, "freq": 660.0, "waveform": "harmonic", "noise": 0.05, "sweep_to": 1320.0}},
        "ui_gear_equip": {"cooldown": 0.06, "max_voices": 4,
            "synth": {"duration": 0.22, "freq": 540.0, "waveform": "impact", "noise": 0.3, "sweep_to": 300.0,
                "tail": {"delay": 0.05, "duration": 0.07, "freq": 980.0, "noise": 0.6, "level": 0.22}}},
        "ui_upgrade": {"cooldown": 0.08, "max_voices": 4,
            "synth": {"duration": 0.5, "freq": 480.0, "waveform": "saw", "noise": 0.2, "sweep_to": 1440.0,
                "tail": {"delay": 0.1, "duration": 0.18, "freq": 1600.0, "noise": 0.7, "level": 0.22}}},
        "ui_error": {"cooldown": 0.06, "max_voices": 4,
            "synth": {"duration": 0.25, "freq": 140.0, "waveform": "square", "noise": 0.3, "sweep_to": 90.0}},
        "ui_purchase_confirm": {"cooldown": 0.1, "max_voices": 3,
            "synth": {"duration": 0.65, "freq": 590.0, "waveform": "harmonic", "noise": 0.06, "sweep_to": 1180.0}},
    })


func _build_ambience_music() -> void:
    var loop_specs: Dictionary = {
        "amb_subway": {"volume_db": -8.0, "synth": {"duration": 5.0, "freq": 90.0, "waveform": "noise", "noise": 0.75, "sweep_to": 60.0, "loop": true}},
        "amb_outskirts": {"volume_db": -8.0, "synth": {"duration": 5.5, "freq": 65.0, "waveform": "noise", "noise": 0.7, "sweep_to": 45.0, "loop": true}},
        "amb_district": {"volume_db": -9.0, "synth": {"duration": 6.0, "freq": 80.0, "waveform": "noise", "noise": 0.6, "sweep_to": 55.0, "loop": true}},
        "amb_arena": {"volume_db": -8.0, "synth": {"duration": 5.0, "freq": 48.0, "waveform": "harmonic", "noise": 0.35, "sweep_to": 33.0, "loop": true}},
        "music_title": {"volume_db": -9.0, "synth": {"duration": 7.0, "freq": 110.0, "waveform": "harmonic", "noise": 0.12, "sweep_to": 165.0, "loop": true}},
        "music_safehouse": {"volume_db": -10.0, "synth": {"duration": 7.0, "freq": 130.0, "waveform": "harmonic", "noise": 0.1, "sweep_to": 195.0, "loop": true}},
        "music_exploration": {"volume_db": -10.0, "synth": {"duration": 7.0, "freq": 98.0, "waveform": "harmonic", "noise": 0.14, "sweep_to": 147.0, "loop": true}},
        "music_combat": {"volume_db": -11.0, "synth": {"duration": 6.0, "freq": 150.0, "waveform": "saw", "noise": 0.2, "sweep_to": 225.0, "loop": true}},
        "music_boss": {"volume_db": -10.0, "synth": {"duration": 6.5, "freq": 70.0, "waveform": "harmonic", "noise": 0.25, "sweep_to": 105.0, "loop": true}},
    }
    for key in loop_specs.keys():
        var cue_id: String = String(key)
        var spec: Dictionary = loop_specs[key]
        var bus: String = BUS_MUSIC if cue_id.begins_with("music_") else BUS_AMBIENCE
        var family: String = "music" if cue_id.begins_with("music_") else "ambience"
        spec["pitch_jitter"] = 0.015
        spec["cooldown"] = 0.2
        spec["max_voices"] = 2 if cue_id.begins_with("music_") else 1
        _add(cue_id, bus, family, spec)
    _add_batch("ambience", BUS_AMBIENCE, {
        "amb_subway_drip": {"volume_db": -8.0, "cooldown": 0.8, "max_voices": 3,
            "synth": {"duration": 0.35, "freq": 1250.0, "waveform": "sine", "noise": 0.2, "sweep_to": 420.0}},
        "amb_outskirts_wind": {"volume_db": -7.0, "cooldown": 1.5, "max_voices": 2,
            "synth": {"duration": 2.2, "freq": 240.0, "waveform": "noise", "noise": 0.8, "sweep_to": 120.0}},
        "amb_district_creak": {"volume_db": -9.0, "cooldown": 2.0, "max_voices": 2,
            "synth": {"duration": 1.4, "freq": 180.0, "waveform": "saw", "noise": 0.35, "sweep_to": 90.0}},
        "amb_arena_hum": {"volume_db": -8.0, "cooldown": 1.0, "max_voices": 1,
            "synth": {"duration": 2.0, "freq": 58.0, "waveform": "harmonic", "noise": 0.28, "sweep_to": 74.0}},
    })


func _build_voice() -> void:
    _add_batch("voice", BUS_VOICE, {
        "voice_opening": {"volume_db": -3.0, "pitch_jitter": 0.03, "cooldown": 0.3, "max_voices": 4,
            "synth": {"duration": 1.8, "freq": 180.0, "waveform": "saw", "noise": 0.35, "sweep_to": 120.0}},
        "voice_kaelen_wake": {"volume_db": -2.0, "pitch_jitter": 0.03, "cooldown": 0.3, "max_voices": 4,
            "synth": {"duration": 1.4, "freq": 210.0, "waveform": "saw", "noise": 0.3, "sweep_to": 160.0}},
        "voice_malakor": {"volume_db": -2.0, "pitch_jitter": 0.03, "cooldown": 0.3, "max_voices": 4,
            "synth": {"duration": 2.0, "freq": 95.0, "waveform": "saw", "noise": 0.4, "sweep_to": 60.0}},
        "voice_serum": {"volume_db": -3.0, "pitch_jitter": 0.03, "cooldown": 0.3, "max_voices": 4,
            "synth": {"duration": 1.6, "freq": 130.0, "waveform": "harmonic", "noise": 0.25, "sweep_to": 260.0}},
        "story_stinger": {"volume_db": -4.0, "pitch_jitter": 0.02, "cooldown": 0.3, "max_voices": 4,
            "synth": {"duration": 1.2, "freq": 330.0, "waveform": "harmonic", "noise": 0.15, "sweep_to": 660.0}},
    })

