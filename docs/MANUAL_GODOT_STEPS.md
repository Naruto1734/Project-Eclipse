# Manual Godot editor steps

Alpha 1.0 is playable without these steps. They are required only to replace procedural placeholders with final art/audio and to produce signed mobile builds.

## 1. Open the project

1. Install Godot 4.3+ with export templates.
2. Open `Project_Eclipse/project.godot`.
3. Confirm **Project → Project Settings → Rendering → Renderer → Rendering Method** is `Mobile`.
4. Confirm the autoload order matches `project.godot`: EventBus, GameState, AudioDatabase, AudioManager, GraphicsSettingsManager, StoreManager, SaveManager, InputRouter, ZoneRouter.
5. Run `res://scenes/main.tscn`.

## 2. Import 3D models and replace procedural meshes

Place models under:

- `assets/models/characters/` — Kaelen, NPC silhouettes.
- `assets/models/enemies/` — Ash-Pup, Aberrant variants, Vorgath, Thorne/Husk/Sovereign.
- `assets/models/environment/` — buildings, tunnel pieces, rubble, workbench, kiosks.
- `assets/models/weapons/` — Pistol, SMG, Shotgun, AR, Sniper, Neural Tamer.

Recommended import settings:

- Use `.glb` where possible; `.gltf` + bin/textures is also fine.
- Enable compressed textures with ETC2/ASTC for mobile.
- Generate collision from meshes only for simple props; use simplified convex/static bodies for buildings and characters.
- Keep the existing physics collision nodes from `WorldBuilder` and replace only the child node named `Mesh`. This preserves footsteps/collision metadata.
- Add `weakpoint` custom metadata to boss/head meshes and `chitin` or `flesh` metadata to damaged bodies so combat audio/hit feedback stays correct.
- For enterable buildings, keep doorway gaps or export doorway collision separately.

## 3. Texture import settings by preset

| Preset | Texture target | Normal maps | Roughness/AO | Notes |
| --- | --- | --- | --- | --- |
| Low | 256×256 | Off | Packed diffuse only | No heavy post-FX; blob/minimal shadows; ~55 m draw distance. |
| Medium | 512×512 | Key buildings and weapons | Roughness maps on key props | Selective shadows; reduced debris; ~90 m draw distance. |
| High | 1024–2048 | All major surfaces/weapons | Albedo + normal + roughness + baked AO | Directional shadows, subtle bloom/fog; ~150 m draw distance. |

Texture import size is an editor import setting and cannot be fully switched at runtime. `GraphicsSettingsManager` adjusts runtime scaling, environment FX, shadows and camera draw distance; import separate texture variants or use Godot import presets for a device-specific build.

For baked AO/lightmaps, author them in your DCC tool or use Godot baking where appropriate and assign them to `assets/materials/`. Enable High preset glow/fog through the WorldEnvironment created by `WorldBuilder`.

## 4. Audio asset slots

Drop `.ogg` (preferred for mobile) or `.wav` files into the matching folders under `assets/audio/`. The expected cue IDs and default paths are defined in `scripts/autoload/audio_database.gd` and listed in `docs/AUDIO_CUE_MAP.md`.

- Ambience and music should be imported with loop enabled.
- Keep one-shot cues short; `AudioManager` already applies pitch/volume jitter, cooldowns and voice caps.
- Runtime code checks `ResourceLoader.exists()` for every file. Missing files use synthesized fallback tones automatically.
- Voice lines use `assets/audio/voice/` and route through the `Voice` bus.
- No ad audio or reward-callback audio exists by design.

## 5. Android 12+ export

1. Install Android SDK Platform 31+, build tools, JDK 17 and the Godot Android export templates.
2. In **Project → Export**, select **Android - Alpha 1.0**.
3. Confirm `min_sdk="31"` for Android 12+ and `arm64-v8a` is the only enabled ABI.
4. Create/sign a debug keystore for device testing and a release keystore for distribution. Set them in the preset; `package/signed=false` is intentional until you add your keystore.
5. Export to `builds/android/`.
6. Install with `adb install -r <apk>` for testing.
7. Keep `permissions/internet=false` for the sandbox build. Enable it only when a real custom-purchase SDK requires network access.

## 6. iOS 15.8.8 through iOS 26 export

iOS export requires macOS, Xcode, command-line tools and Godot iOS export templates.

1. Open **Project → Export → iOS - Alpha 1.0**.
2. Set your Apple developer team, bundle ID and signing identity/provisioning profile.
3. Confirm `application/min_ios_version="15.8.8"`. If Xcode rejects the patch-level value, use `15.8` in the preset and add `MinimumOSVersion=15.8.8` through `application/additional_plist_content`.
4. Export to `builds/ios/`.
5. Test on at least one iOS 15.8.8 device and one current iOS device. The target range extends through iOS 26.
6. Use instrumentation to verify texture memory stays predictable during repeated zone transitions.

## 7. Validate zone cleanup

For each transition — SafeHouse → Outskirts → District → Arena → District — check:

- Only one `MapRoot` child exists under `/root`.
- The previous map root is freed.
- No duplicate `AudioStreamPlayer3D` voices continue after transition.
- `SaveManager` writes `user://eclipse_alpha1_save.json` after major pickups and boss defeats.

## 8. Custom purchases

`StoreManager` is sandbox-only. To connect a real store:

1. Implement `initialize_billing()` with your SDK.
2. Replace the simulated confirmation branch in `purchase()` with SDK purchase/verify/finalize calls.
3. Call `grant_product(product_id)` only after verification.
4. Keep the no-ads rule: never add ad SDK initialization, ad reward callbacks or interstitial placements.

## 9. Performance smoke test

- Low preset on an older Android 12 device and an iOS 15.8.8 device: target stable frame time, minimal shadows, shorter draw distance.
- Medium preset on mid-tier devices.
- High preset on flagship devices with PBR imports and baked AO.
- Watch for audio voice clipping during shotgun fire, multiple Aberrant growls and boss phase transitions; adjust `max_voices`/`cooldown` in `AudioDatabase` if needed.
