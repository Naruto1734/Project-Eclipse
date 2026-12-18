## Project Eclipse / The Ashfall Breach — Alpha 1.0

First playable alpha of the Godot 4 Mobile-renderer 3D action-survival RPG.

### Included

- Four maps: `Subway_SafeHouse` → `Ashfall_Outskirts` → `District_1_Ruins` → `Lab_Checkpoint_Arena`.
- Touch controls, PC keyboard/mouse and gamepad routed through one InputMap action set.
- Combat, dodge i-frames, Aberrant taming, pet commands, modular three-form bosses.
- Skills, gear, weapon upgrades, JSON save/load, ad-free custom store and Low/Medium/High graphics presets.
- Procedural geometry and synthesized audio fallbacks, plus wired texture/model/audio asset banks generated for the export.
- Low/Medium/High material tiers swap albedo/normal/AO textures and post-FX cleanly on the Mobile renderer.

### Published binaries (alpha-1.0)

| Asset | Size | Verification |
| --- | --- | --- |
| `project_eclipse_alpha1.apk` | 693,544,207 bytes (661.4 MiB) | APK v2/v3 signing block present; `classes.dex` and `AndroidManifest.xml` present; all 8 `.bank` files under `assets/assets/packs/`. |
| `ProjectEclipseAlpha1.ipa` | 641,751,515 bytes (612.0 MiB) | Valid `Payload/ProjectEclipseAlpha1.app`; bundle ID `com.eclipse.ashfall.breach`, `MinimumOSVersion` 15.0 (iOS 15 through latest, no upper bound); no provisioning profile or code signature; all 8 banks inside `ProjectEclipseAlpha1.pck`. |

Both assets pass the CI 500 MB gate (> 524,288,000 bytes). The APK came from build run `50104202742`; the iOS 15+ IPA came from build run `50108709141`.

### Build notes

- `project_eclipse_alpha1.apk` — Android 12+ (API 31+), arm64-v8a, **signed with an auto-generated CI test key** so it is installable and playable via `adb install -r` or an APK installer. It is not for Play Store distribution; re-sign with your own keystore for release.
- `ProjectEclipseAlpha1.ipa` — **unsigned iOS export**, ready to sign and sideload with Sideloadly. It cannot be installed directly from the App Store; Sideloadly will apply your Apple ID signing before installation. The iOS job patches the project to the **Compatibility renderer** because Godot 4.3's Mobile/Metal renderer requires Apple A12+; this is what allows iPhone 7 (A10) / iOS 15.8.8 to launch. Android keeps the Mobile renderer.

### Known limitations

- The bundled banks are deterministic generated masters (~590 MiB of packed data); replace the small SVG/WAV source slots and bank config with final art/audio for production.
- Store purchases are sandbox-only; no real billing SDK.
- No ads by design.
- The IPA is unsigned because no Apple signing certificate or provisioning profile was provided.

Full documentation is in the repository: `README.md`, `docs/API_CONTRACT.md`, `docs/CONTROLS.md`, `docs/AUDIO_CUE_MAP.md`, `docs/MANUAL_GODOT_STEPS.md` and `docs/FILE_MANIFEST.md`.
