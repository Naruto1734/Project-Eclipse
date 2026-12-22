# File manifest — Alpha 1.0

Every file in `Project_Eclipse/` and what it does. Alpha runs with zero external binary assets; `.gitkeep` files only mark folders where final art/audio will later be imported.

## Root

| File | Purpose |
| --- | --- |
| `project.godot` | Godot project config: source default Mobile renderer (CI patches the iOS 15 IPA to Compatibility), autoload order, all named InputMap actions (PC + touch + gamepad), 1280×720 canvas, Android/iOS-friendly defaults. |
| `CLAUDE.md` | Build rules and canon: story, four-map flow, input/audio/graphics contracts, monetization rule, definition of done. |
| `README.md` | Overview, run instructions, map flow, input summary and links to the other docs. |
| `.gitignore` | Excludes Godot's generated `.godot/` cache, `.import` files, exported `builds/` and OS noise so only source is committed. |
| `export_presets.cfg` | Android 12+ (min SDK 31, arm64 only, no internet/ad permissions) and iOS 15+ through current iOS (arm64) export presets; CI emits two iOS IPAs with distinct bundle IDs: Compatibility renderer for iOS 15 / pre-A12 devices and Mobile renderer for A12+ devices. |
| `icon.svg` | Procedural app icon used by `project.godot`. |
| `builds/.gdignore` | Keeps exported APK/IPA output out of Godot's resource import. |

## `docs/`

| File | Purpose |
| --- | --- |
| `API_CONTRACT.md` | Authoritative signal/method signatures shared by every subsystem (EventBus, components, managers, databases, cues). |
| `CONTROLS.md` | Full PC/touch control mapping and how both route through the same InputMap actions. |
| `AUDIO_CUE_MAP.md` | All cue families/IDs, bus routing, file slots and the procedural-fallback policy. |
| `MANUAL_GODOT_STEPS.md` | Editor-only work: model/texture/audio import settings, Android/iOS signing/export, zone-cleanup and performance checks. |
| `FILE_MANIFEST.md` | This file. |
| `RELEASE_NOTES_ALPHA1.md` | GitHub Release notes for Alpha 1.0, including APK/IPA build caveats. |

## `.github/`

| File | Purpose |
| --- | --- |
| `workflows/build-alpha.yml` | GitHub Actions workflow: installs Godot 4.3 + export templates, exports the Android APK on Linux and two unsigned iOS IPAs on macOS (iOS 15 Compatibility + A12+ Mobile), then publishes all three to the `alpha-1.0` GitHub Release. |

## `scenes/`

| File | Purpose |
| --- | --- |
| `main.tscn` | Minimal main root referencing `scripts/main.gd`; boots HUD, title screen and `MapRoot`. |
| `maps/subway_safe_house.tscn` | Root for the safe prologue/hub (`scripts/maps/subway_safe_house.gd`). |
| `maps/ashfall_outskirts.tscn` | Root for the ruined-street combat/taming map. |
| `maps/district_1_ruins.tscn` | Root for the semi-open city hub. |
| `maps/lab_checkpoint_arena.tscn` | Root for the boss arena. |

Scenes are intentionally tiny; maps build geometry and actors at runtime so imported models can replace child meshes later without scene rewrites.

## `scripts/`

| File | Purpose |
| --- | --- |
| `main.gd` | App bootstrap: creates `MapRoot` (deferred), instances HUD and TitleScreen, saves on app close. |

### `scripts/autoload/`

| File | Purpose |
| --- | --- |
| `event_bus.gd` | Global typed signals for health, stamina, ammo, inventory, pickups, zones, bosses, pets, skills, currency, store, prompts, effects, saves and settings. |
| `game_state.gd` | Single authoritative player state: health/stats, level/XP/skills, inventory, currency, weapons/upgrades/attachments, gear, pet, progression flags, save serialization. |
| `asset_manifest.gd` | Build asset manifest: static texture/model/audio preloads, tier and zone slot tables, bank paths, zone asset instancing and report API. |
| `asset_pack_loader.gd` | Reads `assets/packs/pack_config.json` (or a user override), validates PEAB1 headers/sizes without loading payloads, exposes pack filters and reports. |
| `material_preset_bank.gd` | Low/Medium/High material bank: caches tiered StandardMaterial3D resources and swaps `material_override` on all `surface_type` meshes on settings/zone events. |
| `input_router.gd` | Unifies `InputMap`, keyboard/mouse, gamepad and virtual sticks/buttons into move/aim vectors and pressed/tap actions; exposes `touch_enabled` and `sprint_override`. |
| `audio_database.gd` | 130+ stable cue IDs with bus, volume/pitch jitter, cooldown, voice cap, six `.ogg`/`.wav` variation slots per cue, zone audio-pack slots and full procedural synth parameters. |
| `audio_manager.gd` | Routes cues to Master/SFX/Ambience/Voice/Music, picks random variations for one-shots, applies jitter/cooldowns/caps, 3D attenuation, crossfaded loops and synthesized WAV fallbacks. |

### `scripts/core/`

| File | Purpose |
| --- | --- |
| `zone_router.gd` | Owns map transitions: stops 3D audio/music, fades HUD, frees the previous `MapRoot` child, instantiates the new scene, applies spawn tag, emits `zone_loaded`. |
| `world_builder.gd` | Procedural geometry factory: boxes/cylinders/rooms/ramps/debris with collision and `surface_type` metadata, lights, and per-zone `WorldEnvironment` (fog/glow/tonemap). |

### `scripts/managers/`

| File | Purpose |
| --- | --- |
| `graphics_settings_manager.gd` | Low/Medium/High presets: texture tier, runtime scaling, MSAA, shadow filter, fog/glow intensity/density, draw distance, debris density; triggers `MaterialPresetBank` and serializes settings. |
| `save_manager.gd` | Versioned JSON at `user://eclipse_alpha1_save.json`; save/load/has/delete plus 60s mobile autosave and `save_requested` hook. |
| `store_manager.gd` | Ad-free custom store: catalog access, simulated billing hook, ownership/grants, currency spend and EventBus notifications. |
| `ui_manager.gd` | Thin indirection so gameplay code can notify/set prompts/open menus through the `"hud"` group without hard widget references. |

### `scripts/data/`

| File | Purpose |
| --- | --- |
| `item_database.gd` | Static item catalog: consumables, ammo, gear and key items with stack limits, heal values, effects, gear slots and stat bonuses. |
| `weapon_database.gd` | Six weapons (Pistol, SMG, Shotgun, AR, Sniper, Neural Tamer) with damage, fire rate, magazine/reserve, ammo item and cue. |
| `boss_database.gd` | Vorgath plus the three-form Director Aris Thorne → The Husk → Sovereign of Ash with thresholds, telegraph cues and loot. |
| `product_database.gd` | Six ad-free products (cosmetics, pet bundles, starter packs, expansion unlocks) with prices and grant payloads. |

### `scripts/components/`

| File | Purpose |
| --- | --- |
| `health_component.gd` | Hit points, i-frames, weakpoint multiplier (1.75×), damage/heal signals, death event and player-only EventBus health updates. |
| `stats_component.gd` | Effective stats from `GameState`, temporary buffs with expiry, effect ticks and cues. |
| `inventory_component.gd` | Local `items` dictionary with `ItemDatabase` stack caps, global-state delegation and serialization. |
| `weapon_component.gd` | Hitscan fire, tracer, ammo/reserve, staged reload, weapon cycling, tamer weakening path and combat cues. |
| `pet_ai.gd` | Tamed companion brain: Follow/Attack/Guard, target detection, steady steering with gravity and acknowledgment growls. |
| `boss_phase_controller.gd` | Cloned boss forms, HP-threshold transitions with brief windows, telegraphed attack requests, defeat cues and loot grants. |

### `scripts/entities/`

| File | Purpose |
| --- | --- |
| `player.gd` | Kaelen: CharacterBody3D movement/sprint/dodge i-frames/jump, orbit camera, aim/fire/reload/swap, interact/tame/command, consumables, footsteps and respawn. |
| `aberrant.gd` | Roaming/chasing Ash-Pup & Aberrant AI with weaken/tame flow, drops, hit feedback and Aggressive behavior for the two outskirts pups. |
| `boss.gd` | Boss actor: visual variants, phase-driven stats/attacks, windups, footfalls, damage forwarding and defeat loot. |
| `loot_container.gd` | Lockers/chests with one-shot persistence flags, animated lid, kind-specific cues and granted loot. |
| `zone_gate.gd` | Requirement-gated exits (flags/items) with prompt, unlock chime and `ZoneRouter.goto_zone` handoff. |
| `pickup.gd` | Ground ammo/medkit/drink/key items with bobbing visuals, pickup cues and one-shot flags. |
| `workbench.gd` | Upgrade station spending credits/scrap to boost gear and weapons. |
| `door.gd` | Hinged interactable door with groan/slam cues and one-shot open state. |
| `pet_companion.gd` | Spawned tamed Aberrant companion that mirrors `GameState.pet` command/level and routes PetAI events. |
| `menu_kiosk.gd` | District interactables that open the Skill/Gear/Pet/Store menu at a chosen tab. |

### `scripts/maps/`

| File | Purpose |
| --- | --- |
| `map_base.gd` | Shared map setup: environment, wired zone asset slot, tiered materials, audio-pack validation, player spawn, zone ambience/music, pickup tracking and safe cleanup helpers. |
| `subway_safe_house.gd` | Zero-enemy prologue: staged awakening intro, movement/door/locker tutorial, starter loadout and stairs to the outskirts. |
| `ashfall_outskirts.gd` | Ruined street with cover and crates; two aggressive Ash-Pups, one weakened pup for the first Neural Collar tame; gate to District 1. |
| `district_1_ruins.gd` | Semi-open blocks with enterable buildings, rooftop/alley loot, roaming Aberrants, workbench, kiosks and store; arena gate. |
| `lab_checkpoint_arena.gd` | Sealed arena: Vorgath or the modular three-form Thorne encounter, boss-gate unlock and return to District 1. |

### `scripts/ui/`

| File | Purpose |
| --- | --- |
| `hud.gd` | CanvasLayer HUD: health/stamina, ammo/weapon, zone name, prompt, notifications, crosshair, boss bar/form, quick slots/cooldowns, BGMI/GTA-style touch controls and menu/fade handling. |
| `virtual_joystick.gd` | Reusable touch stick Control: pointer/touch/mouse drag, clamped vector, press state and visibility helper. |
| `touch_look_pad.gd` | Right-side touch look pad: drag to emit camera look delta for third-person aiming (BGMI/GTA-style camera control). |
| `game_menu.gd` | Tabs for Skill Points, Player Gear, Pet Gear, Custom Store and Settings (graphics, volumes, touch, save/load/delete). |
| `title_screen.gd` | Procedural rift-themed title with New Game, Continue (save-aware), Settings and Quit; starts title music. |

## `assets/`

The repository ships small generated source assets plus committed `.import` metadata so Godot can resolve every static reference on a fresh checkout. Large `.bank` payloads are generated in CI and excluded from Git. Exact drop paths and export steps are in `docs/MANUAL_GODOT_STEPS.md`.

- `textures/low|medium|high/`: 36 tiered SVG albedo/normal/AO slots for six surfaces, preloaded by `AssetManifest`.
- `models/environment/`: four wired zone scene slots (`*_probe.tscn`), preloaded by `AssetManifest`; other model folders remain reserved for production art.
- `audio/<family>/`: generated cue WAV slots (six variations for selected combat/status/monster/boss/voice cues) plus four ambience and three voice streams preloaded by `AssetManifest`. Paths are defined in `scripts/autoload/audio_database.gd` and documented in `docs/AUDIO_CUE_MAP.md`.
- `packs/pack_config.json`: declares eight generated PEAB1 banks totaling 618,659,840 bytes (~590 MiB).
- `packs/*.bank`: generated by `tools/generate_asset_banks.py`; force-included by export filters; never committed.
- `materials/`, `animations/`, `fonts/`, `localizations/`: reserved import slots for later production passes.

## Validation performed

- `Godot_v4.3-stable_win64.exe --headless --editor --quit`: clean import, no script parse errors.
- Headless run of `scenes/main.tscn`: no runtime errors.
- `godot --headless --path . --script res://tools/smoke_asset_wiring.gd`: all four zones loaded in sequence, each with a `WiredAssetSlot_<zone_id>` node and a valid zone audio-pack path; Low/Medium/High swaps both `AssetManifest.current_tier()` and `MaterialPresetBank.report().tier`; no runtime errors.
- Generated-bank verification: 8 PEAB1 banks, 8 valid, 618,661,405 bytes total (local generator) / 618,659,840 bytes declared in CI config; minimum 550,000,000 bytes met.
- `AudioDatabase` reports 130 stable cue IDs; six variation slots are generated for each cue family slot.

The only message seen in headless mode is Godot's own dummy-renderer warning `Parameter "m" is null` for primitive meshes; it does not occur in a real rendering backend and was reproduced with an empty minimal project.
