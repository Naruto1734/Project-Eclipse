## Project Eclipse / The Ashfall Breach — Alpha 1.0 for iOS 15 + A12+

First playable alpha of the Godot 4 3D action-survival RPG. Android keeps the Mobile renderer; iOS ships as two unsigned IPAs so iPhone 7 / iOS 15.8.8 and A12+ devices can both launch.

### Controls update

- BGMI/GTA-style open-world controls.
- PC: `WASD` move, `Shift` sprint, `Space` jump, `Alt`/`V` dodge, hold `RMB` to look/aim, `LMB` fire.
- Touch: left joystick move/sprint, right-side drag look pad, dedicated `JUMP`/`DODGE`/`AIM`/`FIRE`/`CROUCH` buttons.

### Included

- Four maps: `Subway_SafeHouse` → `Ashfall_Outskirts` → `District_1_Ruins` → `Lab_Checkpoint_Arena`.
- Touch controls, PC keyboard/mouse and gamepad routed through one InputMap action set.
- Combat, dodge i-frames, Aberrant taming, pet commands, modular three-form bosses.
- Skills, gear, weapon upgrades, JSON save/load, ad-free custom store and Low/Medium/High graphics presets.
- Procedural geometry and synthesized audio fallbacks, plus wired texture/model/audio asset banks generated for the export.
- Low/Medium/High material tiers swap albedo/normal/AO textures and post-FX cleanly; Android uses the Mobile renderer, the iOS 15 build uses the Compatibility renderer, and the A12+ iOS build uses the Mobile renderer.

### Published binaries (alpha-1.0)

| Asset | Size | Verification |
| --- | --- | --- |
| `project_eclipse_alpha1.apk` | 693,544,207 bytes (661.4 MiB) | APK v2/v3 signing block present; `classes.dex` and `AndroidManifest.xml` present; all 8 `.bank` files under `assets/assets/packs/`. |
| `ProjectEclipseAlpha1_iOS15.ipa` | 641,751,717 bytes (612.0 MiB) | **Alpha 1.0 for iOS 15**; Compatibility renderer (OpenGL ES 3); bundle `com.eclipse.ashfall.breach.ios15`; `MinimumOSVersion` 15.0; unsigned; valid `Payload/ProjectEclipseAlpha1_iOS15.app`; all 8 banks inside the PCK. |
| `ProjectEclipseAlpha1_A12Plus.ipa` | 641,751,720 bytes (612.0 MiB) | **A12+ Mobile**; Mobile/Metal renderer; bundle `com.eclipse.ashfall.breach.a12plus`; `MinimumOSVersion` 15.0; unsigned; valid `Payload/ProjectEclipseAlpha1_A12Plus.app`; all 8 banks inside the PCK. |

All three assets pass the CI 500 MB gate (> 524,288,000 bytes). Latest iOS variants were verified from build run `50243662327`; this release is refreshed by the latest workflow run that publishes APK + both iOS IPAs.

### Build notes

- `project_eclipse_alpha1.apk` — Android 12+ (API 31+), arm64-v8a, **signed with an auto-generated CI test key** so it is installable and playable via `adb install -r` or an APK installer. It is not for Play Store distribution; re-sign with your own keystore for release.
- `ProjectEclipseAlpha1_iOS15.ipa` — **Alpha 1.0 for iOS 15**. Use this build on iPhone 7 (A10) / iOS 15.8.8 and other pre-A12 devices. Godot 4.3's Mobile/Metal renderer requires Apple A12+, so this build uses the Compatibility renderer (OpenGL ES 3) instead.
- `ProjectEclipseAlpha1_A12Plus.ipa` — **A12+ Mobile**. Use this build on iPhone XS/XR and newer. It keeps the Mobile/Metal renderer for the higher-quality visual path.
- The two iOS IPAs use different bundle identifiers, so they can be installed side by side. Both are **unsigned** and must be signed and installed with Sideloadly (or another sideload tool); neither can be installed directly from the App Store. Both declare iOS 15.0 as the minimum version with no upper bound.

### Known limitations

- The bundled banks are deterministic generated masters (~590 MiB of packed data); replace the small SVG/WAV source slots and bank config with final art/audio for production.
- Store purchases are sandbox-only; no real billing SDK.
- No ads by design.
- The iOS IPAs are unsigned because no Apple signing certificate or provisioning profile was provided.

Full documentation is in the repository: `README.md`, `docs/API_CONTRACT.md`, `docs/CONTROLS.md`, `docs/AUDIO_CUE_MAP.md`, `docs/MANUAL_GODOT_STEPS.md` and `docs/FILE_MANIFEST.md`.
