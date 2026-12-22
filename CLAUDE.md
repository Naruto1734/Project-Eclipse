# Project Eclipse / The Ashfall Breach — Alpha 1.0 Build Rules

## Product identity

- Genre: 3D semi-open / hub-and-spoke story action-survival RPG.
- Platforms: Android 12+ (API 31+) and iOS 15 through the latest iOS release (no upper bound), plus PC keyboard/mouse test support.
- Engine/renderer: Godot 4.x with the **Mobile** renderer on Android, and the **Compatibility** renderer for iOS exports so pre-A12 devices (e.g. iPhone 7) can launch.
- Monetization: **zero ads**. No forced, rewarded, banner, interstitial, or reward-callback ad SDK. Purchases are custom and use the `StoreManager` purchase hooks only.
- Art direction: gritty urban realism. Target High preset quality near GTA IV; Medium near GTA San Andreas; Low remains readable on older iOS 15 devices and Android 12 devices.
- Asset target: design import slots and asset folders for a **500 MB+** final bundle. Alpha runs immediately with procedural geometry and synthesized audio fallbacks.

## Story canon

Kaelen Vance survives the night violet-black rift fog tears open in New Veridia and releases The Aberrants. In the underground transit tunnel, Malakor, the Bone-Weaver kills Kaelen's family while Kaelen is sealed behind a blast door and exposed to a leaking military serum. The serum grants resilience and psychic/neural resonance that lets Kaelen tame smaller Aberrants. Kaelen hunts the Apex Bosses and uncovers who opened the rifts.

## Fixed map flow

1. `Subway_SafeHouse` — safe prologue/hub, zero enemies. Awakening intro teaches movement, door opening, locker looting (starter Pistol, Bandage, Energy Drink). Stairs lead to `Ashfall_Outskirts`.
2. `Ashfall_Outskirts` — ruined street, cover, loot crates, two aggressive Ash-Pups and one weakened Ash-Pup tameable with a Neural Collar. Leads to `District_1_Ruins`.
3. `District_1_Ruins` — free-roam semi-open city blocks, enterable buildings, rooftop/alley loot, roaming small monsters to hunt/tame, workbench/upgrade station, Skill/Gear/Pet menus, ad-free Custom Store.
4. `Lab_Checkpoint_Arena` — boss arena with locked gates. Supports modular 3-form bosses (Director Aris Thorne [Human] -> The Husk [after Form 1 HP reaches 0] -> Sovereign of Ash [at 50% HP of Form 2]) with brief transformation windows and telegraphed attacks. Also supports standard one-form bosses such as Vorgath, The Flayed Hound. Defeat unlocks progression, loot/blueprints and return to `District_1_Ruins`.

## Input contract

All controls must be routed through named InputMap actions. Keyboard/mouse and touch virtual controls emit or read the same actions.

- Move: left virtual joystick / `WASD`.
- Sprint: outer stick press / `Shift`.
- Jump: Jump button / `Space`.
- Dodge roll with brief i-frames: Dodge button / `Alt` or `V`.
- Crouch: Crouch button / `Ctrl` or `C`.
- Look/aim camera: drag right-side look pad on touch; hold right mouse / aim action to look-aim on PC.
- Aim: Aim button / hold right mouse / LT.
- Fire: Fire button / left mouse / RT.
- Reload: `R`. Weapon swap: `1`–`5` or cycle button across Pistol, SMG, Shotgun, AR, Sniper, Neural Tamer.
- Interact: context button / `E` for doors, lockers, chests, pickups and zone gates.
- Consumables: quick-tap Medkit (`Q`) and Drink (`F`) icons with cooldowns and active effect timers.
- Tame: `T` when a weakened small monster is in range. Command: `G` cycles Follow, Attack, Guard.
- Menus: top menu button / `Tab` or `I` for Skill Points, Player Gear, Pet Gear and Custom Store.

## Engineering rules

- Use GDScript with static types where practical. Keep scenes small and procedural; no binary assets are required for Alpha to run.
- Reusable components live in `scripts/components/` and must not assume a specific map.
- Cross-system communication uses `EventBus` signals; avoid hard references from gameplay code to UI widgets.
- Entity visuals, collision, lights and environment geometry are built by `WorldBuilder` so imported models can replace them later by swapping mesh children.
- Each map has one `.tscn` root referencing a script in `scripts/maps/`. `ZoneRouter` owns transitions and must free the previous map before loading the next, stopping 3D audio voices and preventing scene accumulation.
- `GameState` is the single authoritative player/inventory/progression state. `SaveManager` serializes it to `user://eclipse_alpha1_save.json`.
- `StoreManager` exposes simulated billing hooks; no SDK-specific code is allowed in gameplay or UI.
- Never reference a non-existent resource path directly. Audio code should query `AudioDatabase`, check `ResourceLoader.exists()`, and fall back to synthesized tones.

## Audio contract

Every cue below is identified by a stable string ID in `AudioDatabase`. `AudioManager` routes it to `Master`, `SFX`, `Ambience`, `Voice`, or `Music`, applies randomized pitch/volume jitter, voice caps and per-cue cooldowns, and uses 3D distance attenuation when a world position is supplied.

Required cue families:

- Movement: concrete, wet_asphalt, metal_grate, wood_floor, dirt_rubble and water_puddle footstep sets with walk/sprint/crouch cadence; dodge cloth/impact; jump takeoff/landing; low-stamina panting; serum pulse hum.
- Interactions: rusted locker creak/latch, steel door groan/slam, wooden/metal chest pop, ammo/medkit/drink pickup clinks, keycard/gate unlock chime, zone transition whoosh/rumble.
- Combat: per-weapon firing tail/transient/mechanical action for Pistol, SMG, Shotgun, AR and Sniper; dry click; staged reload; bullet whiz/ricochet; flesh/chitin hits; headshot/weak-point cue.
- Status: bandage rip/wrap, medkit zip/heal pulse, drink crack/gulp, buff activated/expiring, low HP heartbeat loop, damage grunt/impact.
- Monsters/pets: skitter, breathing/growl, weakened/stunned telegraph, Neural Collar launch/lock hum, tame success chime, happy chirp, Follow/Attack/Guard acknowledgment, pet attack/hurt.
- Bosses: heavy footfall/ground shake, roar/charge telegraph, Form 2 wet bone/chitin tear + sub-bass drop, Form 3 rift surge/roar, defeat fanfare.
- UI: hover/tap tick, skill allocate chime, gear equip/upgrade ratchet, insufficient-resource buzz, purchase confirmation chime.
- Ambience/music: subway rain/drips/sirens, outskirts rain/wind, district urban wind/ruins creaks, boss drone, narrative stingers/voiceover.

Each database entry may provide `.ogg`/`.wav` files under `assets/audio/` plus a procedural fallback. The game must work before those files are imported.

## Graphics contract

- `GraphicsSettingsManager` exposes Low, Medium and High presets.
- High: high-res PBR textures (1024–2048 albedo/normal/roughness), directional shadows, baked AO, subtle bloom/fog.
- Medium: 512 textures, normal maps on key buildings/weapons, selective shadows, reduced debris.
- Low: 256 textures, simple diffuse materials, no heavy post-FX, blob/minimal shadows, shorter draw distance.
- Runtime code adjusts scalable settings and environment/light properties. Texture import sizes and baked AO remain editor/manual import steps documented in `docs/MANUAL_GODOT_STEPS.md`.

## File conventions

- `project.godot` owns InputMap actions and autoload order.
- `scripts/autoload/` contains EventBus, GameState, AudioDatabase, AudioManager and InputRouter.
- `scripts/managers/` contains GraphicsSettingsManager, SaveManager, StoreManager and UIManager.
- `scripts/core/` contains ZoneRouter and WorldBuilder.
- `scripts/data/` contains weapon/item/boss/product databases.
- `scripts/components/` contains HealthComponent, StatsComponent, InventoryComponent, WeaponComponent, PetAI and BossPhaseController.
- `scripts/entities/` contains Player and world actors.
- `scripts/maps/` contains one script per discrete map.
- `scripts/ui/` contains HUD, touch controls and menu screens.
- Placeholder `.gitkeep` files mark import-ready asset folders; do not invent fake binaries.

## Definition of Alpha 1.0 done

- Open `res://scenes/main.tscn` and start a new game without missing-resource errors.
- Play through safehouse tutorial, outskirts combat/taming, district hub systems and arena boss encounter.
- Touch controls and PC keyboard/mouse both drive the same named actions.
- Save/load, settings, inventory, skills, gear, store and audio fallbacks work offline.
- Switching maps frees the old map and does not leave duplicate timers/voices.
