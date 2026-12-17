# Audio cue map

`AudioDatabase` is the single source of truth. Every cue has a stable ID, a bus, procedural synth parameters, six optional `.ogg`/`.wav` variation slots, pitch jitter, cooldown and a mobile-safe voice cap. `AudioManager` checks the statically wired `AssetManifest` stream first, then variation file slots, and synthesizes a fallback when no file is present. Loops are deterministic; one-shots pick a random variation on each playback.

## Buses

| Bus | Used for |
| --- | --- |
| `Master` | Final output |
| `SFX` | Movement, interactions, combat, status, monsters, bosses, UI |
| `Ambience` | Rain, wind, sirens, tunnel drips, ruins creaks, arena drone |
| `Voice` | Narrative voiceover and stingers |
| `Music` | Title, safehouse, exploration, combat, boss themes |

## Footsteps

`footstep_<surface>_<gait>` for surfaces `concrete`, `wet_asphalt`, `metal_grate`, `wood_floor`, `dirt_rubble`, `water_puddle` and gaits `walk`, `sprint`, `crouch`.

Runtime file slots emitted by `AudioDatabase` use the `movement` family: `res://assets/audio/movement/footstep_concrete_walk.ogg`, `_02.ogg` … `_06.ogg`. A legacy `assets/audio/footsteps/` folder is kept for hand-authored drops, but code resolves `movement/` first.

## One-shot SFX

| Family | Cue IDs |
| --- | --- |
| Movement/status | `dodge_cloth`, `dodge_impact`, `jump_takeoff`, `jump_land`, `stamina_pant`, `serum_pulse` |
| Interactions | `locker_creak`, `locker_latch`, `door_groan`, `door_slam`, `chest_wood_pop`, `chest_metal_pop`, `pickup_ammo`, `pickup_medkit`, `pickup_drink`, `keycard_unlock`, `gate_unlock`, `zone_transition` |
| Guns/combat | `gun_pistol_fire`, `gun_smg_fire`, `gun_shotgun_fire`, `gun_ar_fire`, `gun_sniper_fire`, `gun_dry_click`, `reload_mag_release`, `reload_slide_rack`, `reload_pistol_mag`, `reload_smg_mag`, `reload_shotgun_shells`, `reload_ar_mag`, `reload_sniper_bolt`, `bullet_whiz`, `ricochet_metal`, `ricochet_concrete`, `hit_flesh`, `hit_chitin`, `hit_headshot`, `hit_weakpoint`, `tamer_dart`, `tamer_lock`, `weapon_jam_clear` |
| Consumables/status | `bandage_rip`, `bandage_wrap`, `medkit_zip`, `medkit_heal`, `medkit_use`, `medkit_heal_pulse`, `drink_crack`, `drink_gulp`, `drink_use`, `buff_activated`, `buff_expiring`, `low_hp_heartbeat`, `damage_grunt`, `damage_impact` |
| Monsters/pets | `ashpup_skitter`, `ashpup_breath`, `ashpup_growl`, `aberrant_skitter`, `aberrant_growl`, `aberrant_pained_yelp`, `weakened_telegraph`, `stunned_telegraph`, `monster_weakened_pulse`, `collar_launch`, `collar_lock_hum`, `collar_lock_ready`, `tame_success`, `pet_happy_chirp`, `pet_follow_ack`, `pet_attack_ack`, `pet_guard_ack`, `pet_command_cycle`, `pet_attack`, `pet_hurt` |
| Bosses | `boss_footfall`, `boss_ground_shake`, `boss_roar`, `boss_charge_windup`, `boss_form1_charge`, `boss_form2_mutate`, `boss_form2_tear`, `boss_form3_awaken`, `boss_form3_rift_surge`, `boss_phase_transition`, `boss_defeat`, `boss_loot_fanfare` |
| UI | `ui_hover`, `ui_tap`, `ui_skill_allocate`, `ui_gear_equip`, `ui_upgrade`, `ui_error`, `ui_purchase_confirm` |

## Looping beds

| Cue | Intended use |
| --- | --- |
| `amb_subway` | Rain, tunnel drips, distant sirens in `Subway_SafeHouse` |
| `amb_outskirts` | Rain and wind in `Ashfall_Outskirts` |
| `amb_district` | Eerie urban wind and distant ruins creaks |
| `amb_arena` | Tense low drone during boss fights |
| `amb_subway_drip`, `amb_outskirts_wind`, `amb_district_creak`, `amb_arena_hum` | Zone texture layers for one-shot ambience detail |
| `music_title`, `music_safehouse`, `music_exploration`, `music_combat`, `music_boss` | Music beds |
| `low_hp_heartbeat` | Critical-health loop on `SFX` |

`ZoneRouter` starts `amb_<zone>` and zone music automatically. `AudioManager.play_ambience("Subway_SafeHouse")` maps to `amb_subway`, and so on.

## Voice/story

| Cue | Use |
| --- | --- |
| `voice_opening` | Violet-black fog and family loss narration |
| `voice_kaelen_wake` | Kaelen wakes behind the blast door |
| `voice_serum` | Military serum exposure and neural resonance |
| `voice_malakor` | Malakor, the Bone-Weaver stinger |
| `story_stinger` | General narrative hit |

## Replacement workflow

1. Export final audio at 44.1 kHz or 48 kHz, mono for one-shots, stereo for ambience/music.
2. Encode `.ogg` Vorbis for mobile; keep `.wav` only for short UI/transient sounds.
3. Drop up to six variations at `assets/audio/<family>/<cue_id>[_02.._06].ogg|.wav`; `AudioDatabase.get_variation_paths(cue_id)` reports the exact slots.
4. Enable loop on ambience/music/heartbeat imports; one-shots are chosen randomly from the available variations.
5. For large zone beds, update `assets/packs/pack_config.json` and regenerate banks with `tools/generate_asset_banks.py`.
6. Play the game with files present; no code changes are required.
